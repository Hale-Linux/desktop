/*
    All chats, the last one used at the top.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

ListView {
    id: chats

    required property Chat chat
    signal picked

    model: chat.list
    clip: true
    spacing: 4
    boundsBehavior: Flickable.StopAtBounds
    Accessible.role: Accessible.List
    Accessible.name: Hale.Words.chats
    delegate: Past {
        required property var modelData
        width: chats.width
        one: modelData
        owner: chats.chat.ownerOf(modelData)
        now: modelData.id === chats.chat.at
        deletable: true
        onTriggered: {
            chats.chat.go(modelData.id);
            chats.picked();
        }
        onRemoved: chats.chat.remove(modelData.id)
        onActiveFocusChanged: if (activeFocus) {
            chats.positionViewAtIndex(chats.chat.list.findIndex(one => one.id === modelData.id), ListView.Contain);
        }
    }
    Hale.Copy {
        parent: chats
        x: 8
        y: 16
        visible: chats.count === 0
        color: Hale.Look.text3
        text: Hale.Words.noChats
    }
    Rectangle {
        parent: chats
        visible: chats.contentHeight > chats.height
        x: chats.width + 4
        width: 2
        radius: 1
        color: Hale.Look.border
        y: chats.visibleArea.yPosition * chats.height
        height: Math.max(24, chats.visibleArea.heightRatio * chats.height)
    }
}
