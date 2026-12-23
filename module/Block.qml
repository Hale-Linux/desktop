/*
    The one main action of a page: a filled block that stands on the line.
*/
import QtQuick

Item {
    id: block

    property alias text: label.text
    property bool marked: activeFocus
    signal triggered

    implicitWidth: label.implicitWidth + 40
    implicitHeight: 38
    activeFocusOnTab: enabled

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.focusable: true
    Accessible.onPressAction: block.triggered()

    Keys.onReturnPressed: block.triggered()
    Keys.onEnterPressed: block.triggered()
    Keys.onSpacePressed: block.triggered()

    Rectangle {
        anchors.fill: parent
        // it stands on the line, so only the upper corners are free
        topLeftRadius: Look.radius
        topRightRadius: Look.radius
        color: area.pressed ? Look.faint(Look.block, 0.86) : Look.block
    }
    Rectangle {
        visible: block.marked
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Look.heavy
        color: Look.accent
    }
    Copy {
        id: label
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 }
        weight: Font.DemiBold
        color: Look.blockInk
        Accessible.ignored: true
    }
    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: block.triggered()
    }
}
