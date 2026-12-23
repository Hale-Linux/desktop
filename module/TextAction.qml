/*
    Coloured text that can be clicked. The heavy line below it says that it has the focus.
*/
import QtQuick

Item {
    id: action

    property alias text: label.text
    property alias size: label.size
    property color ink: Look.accentText
    property bool marked: activeFocus
    signal triggered

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight + 8
    baselineOffset: label.y + label.baselineOffset
    activeFocusOnTab: enabled
    opacity: enabled ? 1 : 0.5

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.focusable: true
    Accessible.onPressAction: action.triggered()

    Keys.onReturnPressed: action.triggered()
    Keys.onEnterPressed: action.triggered()
    Keys.onSpacePressed: action.triggered()

    Copy {
        id: label
        anchors.verticalCenter: parent.verticalCenter
        size: 15
        weight: Font.Medium
        color: area.containsMouse || action.marked ? Look.text : action.ink
        Accessible.ignored: true
    }
    Rectangle {
        visible: action.marked
        anchors { left: label.left; right: label.right; top: label.bottom; topMargin: 1 }
        height: Look.line
        color: Look.accent
    }
    MouseArea {
        id: area
        anchors { fill: parent; margins: -6 }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: action.triggered()
    }
}
