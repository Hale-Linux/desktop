/*
    Coloured text that can be clicked, for what stands among words. Its ground shows below the pointer.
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

    Plate {
        anchors { fill: label; leftMargin: -8; rightMargin: -8; topMargin: -4; bottomMargin: -4 }
        warm: area.containsMouse
        focused: action.marked
    }
    Copy {
        id: label
        anchors.verticalCenter: parent.verticalCenter
        // whoever gives it less room than its words need gets them shortened, not laid over the neighbour
        width: Math.min(implicitWidth, action.width)
        elide: Text.ElideRight
        size: 15
        weight: Font.Medium
        color: area.containsMouse || action.marked ? Look.text : action.ink
        Accessible.ignored: true
    }
    MouseArea {
        id: area
        anchors { fill: parent; margins: -6 }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: action.triggered()
    }
}
