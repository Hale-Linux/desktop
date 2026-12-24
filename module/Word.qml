/*
    A word of the strip that opens a sheet.
*/
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore

Item {
    id: word

    property alias text: label.text
    property alias weight: label.weight
    property alias drawing: glyph.name
    // what a click leads to, told below the pointer
    property string tip: ""
    property bool open: false
    // before the word
    default property alias before: row.data
    signal triggered

    Layout.minimumWidth: implicitWidth
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: Look.stripHeight
    implicitHeight: Look.stripHeight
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
        Glyph {
            id: glyph
            visible: name !== ""
            size: 18
            color: label.color
        }
    }
    Copy {
        id: label
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        onStrip: true
        color: area.containsMouse || word.open ? Look.text : Look.text2
        Accessible.ignored: true
    }
    PlasmaCore.ToolTipArea {
        anchors.fill: parent
        active: word.tip !== "" && !word.open
        mainText: word.tip
        textFormat: Text.PlainText
        location: Look.above ? PlasmaCore.Types.TopEdge : PlasmaCore.Types.BottomEdge
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: word.triggered()
        }
    }
}
