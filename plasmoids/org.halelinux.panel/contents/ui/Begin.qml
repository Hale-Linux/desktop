/*
    A new chat: a sentence and three things worth asking, in the middle of the panel.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Hale.Rolls {
    id: begin

    required property Chat chat
    signal picked(string text)
    signal picture

    Item {
        width: begin.width
        height: Math.max(begin.height, column.height + 32)

        Column {
            id: column
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 8

            Hale.Ring {
                anchors.horizontalCenter: parent.horizontalCenter
                size: 44
            }
            Item { width: 1; height: 6 }
            Hale.Heading {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                size: 24
                wrapMode: Text.Wrap
                text: Hale.Words.whatToDo
            }
            Hale.Copy {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(parent.width, Hale.Look.type(340))
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                size: 15
                text: Hale.Words.howToBegin
            }
            Item { width: 1; height: 10 }
            Idea {
                drawing: "image"
                text: Hale.Words.likeScreenshot
                onTriggered: begin.picture()
            }
            Repeater {
                model: Hale.Words.ideas.slice(0, 2)
                delegate: Idea {
                    required property var modelData
                    drawing: modelData.drawing
                    text: modelData.text
                    onTriggered: begin.picked(text)
                }
            }
        }
    }

    component Idea: Item {
        id: idea
        property alias drawing: glyph.name
        property alias text: words.text
        signal triggered

        width: begin.width
        height: Math.max(48, words.height + 22)
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: text
        Accessible.onPressAction: idea.triggered()
        Keys.onReturnPressed: idea.triggered()
        Keys.onSpacePressed: idea.triggered()
        readonly property bool warm: area.containsMouse || activeFocus

        Hale.Plate {
            anchors.fill: parent
            solid: true
            warm: idea.warm
            focused: idea.activeFocus
        }
        Hale.Glyph {
            id: glyph
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            size: 22
            color: Hale.Look.accent
        }
        Hale.Copy {
            id: words
            anchors { left: glyph.right; leftMargin: 12; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            wrapMode: Text.Wrap
            size: 15
            color: Hale.Look.text
            Accessible.ignored: true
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
