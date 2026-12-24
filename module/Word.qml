/*
    A word of the strip that opens a sheet.
*/
import QtQuick
import QtQuick.Layouts

Item {
    id: word

    property alias text: label.text
    property alias weight: label.weight
    property bool open: false
    // before the word
    default property alias before: row.data
    signal triggered

    Layout.minimumWidth: implicitWidth
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: Look.stripHeight
    implicitWidth: Math.ceil(row.implicitWidth + label.implicitWidth + (row.implicitWidth > 0 ? 8 : 0)) + 24

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: word.triggered()
    activeFocusOnTab: true
    Keys.onReturnPressed: word.triggered()
    Keys.onSpacePressed: word.triggered()

    Plate {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: Look.placeHeight
        warm: area.containsMouse
        on: word.open
    }
    Row {
        id: row
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
    }
    Copy {
        id: label
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        onStrip: true
        color: area.containsMouse || word.open ? Look.text : Look.text2
        Accessible.ignored: true
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: word.triggered()
    }
}
