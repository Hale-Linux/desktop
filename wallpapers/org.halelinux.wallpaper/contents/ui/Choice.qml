/*
    One thing the desktop can show, as a small picture with its name.
*/
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: choice

    property string title
    property bool chosen: false
    default property alias content: board.data
    signal picked

    width: 176
    height: 99 + 34
    activeFocusOnTab: true
    Accessible.role: Accessible.RadioButton
    Accessible.name: title
    Accessible.checkable: true
    Accessible.checked: chosen
    Accessible.onPressAction: choice.picked()
    Keys.onReturnPressed: choice.picked()
    Keys.onSpacePressed: choice.picked()

    Item {
        id: board
        width: choice.width
        height: 99
        clip: true
    }
    Rectangle {
        anchors.fill: board
        color: "transparent"
        border { width: 1; color: Qt.alpha(Kirigami.Theme.textColor, area.containsMouse || choice.activeFocus ? 0.6 : 0.2) }
    }
    Text {
        id: name
        anchors { left: parent.left; right: parent.right; top: board.bottom; topMargin: 6 }
        elide: Text.ElideRight
        color: Kirigami.Theme.textColor
        font: Kirigami.Theme.defaultFont
        textFormat: Text.PlainText
        text: choice.title
        Accessible.ignored: true
    }
    // the heavy part of the line, as everywhere in Hale
    Rectangle {
        visible: choice.chosen || choice.activeFocus
        anchors { left: parent.left; top: name.bottom; topMargin: 2 }
        width: Math.min(name.implicitWidth, name.width)
        height: choice.chosen ? 3 : 1
        color: Kirigami.Theme.highlightColor
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            choice.forceActiveFocus();
            choice.picked();
        }
    }
}
