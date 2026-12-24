/*
    The one main action of a page: a filled block that stands on the line.
*/
import QtQuick

Item {
    id: block

    property alias text: label.text
    property bool marked: activeFocus
    // it stands on the line, so only the upper corners are free, or hangs from it
    property bool hangs: false
    signal triggered

    implicitWidth: label.implicitWidth + 40
    implicitHeight: Math.max(38, label.implicitHeight + 14)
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
        topLeftRadius: block.hangs ? 0 : Look.radius
        topRightRadius: block.hangs ? 0 : Look.radius
        bottomLeftRadius: block.hangs ? Look.radius : 0
        bottomRightRadius: block.hangs ? Look.radius : 0
        color: area.pressed ? Look.faint(Look.block, 0.86) : Look.block
    }
    Rectangle {
        visible: block.marked
        anchors { left: parent.left; right: parent.right }
        y: block.hangs ? 0 : parent.height - height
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
