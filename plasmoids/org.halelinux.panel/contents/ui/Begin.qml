/*
    A new chat: a few things worth asking, and the way back to the last ones.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Hale.Rolls {
    id: begin

    required property Chat chat
    signal picked(string text)
    signal picture

    Column {
        width: begin.width
        spacing: 10

        Hale.Heading {
            width: parent.width
            size: 26
            wrapMode: Text.Wrap
            text: Hale.Words.whatToDo
        }
        Item { width: 1; height: 4 }
        Idea {
            drawing: "image"
            text: Hale.Words.likeScreenshot
            onTriggered: begin.picture()
        }
        Repeater {
            model: Hale.Words.ideas
            delegate: Idea {
                required property var modelData
                drawing: modelData.drawing
                text: modelData.text
                onTriggered: begin.picked(text)
            }
        }
        Item { width: 1; height: 14; visible: last.count > 0 }
        Hale.Copy {
            visible: last.count > 0
            size: 14
            color: Hale.Look.text3
            text: Hale.Words.lastChats
        }
        Repeater {
            id: last
            model: begin.chat.list.slice(0, 5)
            delegate: Past {
                required property var modelData
                width: begin.width
                one: modelData
                owner: begin.chat.ownerOf(modelData)
                onTriggered: begin.chat.go(modelData.id)
            }
        }
    }

    component Idea: Item {
        id: idea
        property alias drawing: glyph.name
        property alias text: words.text
        signal triggered

        width: begin.width
        height: Math.max(40, words.height + 14)
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: text
        Accessible.onPressAction: idea.triggered()
        Keys.onReturnPressed: idea.triggered()
        Keys.onSpacePressed: idea.triggered()
        readonly property bool warm: area.containsMouse || activeFocus

        Hale.Glyph {
            id: glyph
            anchors.verticalCenter: parent.verticalCenter
            size: 22
            color: idea.warm ? Hale.Look.accent : Hale.Look.text3
        }
        Hale.Copy {
            id: words
            anchors { left: glyph.right; leftMargin: 14; right: parent.right; verticalCenter: parent.verticalCenter }
            wrapMode: Text.Wrap
            size: 15
            color: idea.warm ? Hale.Look.text : Hale.Look.text2
            Accessible.ignored: true
        }
        Rectangle {
            visible: idea.activeFocus
            anchors { left: words.left; bottom: parent.bottom }
            width: words.contentWidth
            height: Hale.Look.line
            color: Hale.Look.accent
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: idea.triggered()
        }
    }
}
