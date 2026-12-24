/*
    What stands on the paper of the side panel: the name of the chat, what was said or the list of
    chats, and the line one writes on.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

FocusScope {
    id: talk

    // the list of chats lies over the messages
    property bool listing: false
    readonly property int side: 28
    property alias told: talked.told
    signal leave

    function begin(): void {
        talked.begin();
        write.take();
    }
    function end(): void {
        listing = false;
        write.choosing = false;
        talked.end();
    }
    // Escape goes back from the list first
    function back(): bool {
        if (write.choosing) {
            write.choosing = false;
            write.take();
            return true;
        }
        const was = listing;
        listing = false;
        write.take();
        return was;
    }
    function fresh(): void {
        listing = false;
        talked.fresh();
        write.take();
    }
    function step(by: int): void {
        listing = false;
        talked.step(by);
        write.take();
    }

    Chat {
        id: talked
        onRefused: (text, pictures) => write.giveBack(text, pictures)
        onAnswered: text => write.say(text !== "" ? Hale.Marks.plain(text) : Hale.Words.outcome(String(current.state ?? "")))
    }

    DropArea {
        id: drop
        anchors.fill: parent
        onEntered: event => event.accepted = event.hasUrls || event.hasText
        onDropped: event => {
            if (event.hasUrls && write.album.addAll(event.urls) > 0) {
                event.accept(Qt.CopyAction);
            } else if (event.hasText && !event.hasUrls) {
                write.insert(event.text);
                event.accept(Qt.CopyAction);
            }
            write.take();
        }
    }

    Item {
        id: head
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: talk.side; rightMargin: talk.side - 4; topMargin: 26 }
        height: name.height + ways.height + 8

        Hale.Heading {
            id: name
            width: parent.width - shut.width - 12
            size: 22
            elide: Text.ElideRight
            text: talk.listing ? Hale.Words.chats : talked.blank ? Hale.Words.newChat : talked.title || Hale.Words.newChat
        }
        Sign {
            id: shut
            anchors { right: parent.right; verticalCenter: name.verticalCenter }
            drawing: "close"
            text: Hale.Words.close
            onTriggered: talk.leave()
        }
        Row {
            id: ways
            anchors { top: name.bottom; topMargin: 6 }
            spacing: 22
            Hale.TextAction {
                text: talk.listing ? Hale.Words.back : Hale.Words.chats
                visible: talked.reachable && (talk.listing || talked.list.length > 0)
                onTriggered: talk.listing = !talk.listing
            }
            Hale.TextAction {
                text: Hale.Words.newChat
                visible: talked.reachable && (talk.listing || !talked.blank)
                onTriggered: talk.fresh()
            }
            Hale.TextAction {
                text: Hale.Words.inMemo
                visible: talked.reachable && !talk.listing && !talked.blank && talked.at !== ""
                onTriggered: Hale.Session.openChat(talked.at, undefined, talked.say)
            }
        }
    }
    Rectangle {
        id: rule
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 14; leftMargin: talk.side; rightMargin: talk.side }
        height: 1
        color: Hale.Look.hairline
    }

    Item {
        id: middle
        anchors { left: parent.left; right: parent.right; top: rule.bottom; bottom: write.top }

        Loader {
            anchors { fill: parent; leftMargin: talk.side; rightMargin: talk.side; topMargin: 24 }
            active: !talked.reachable || !talk.listing && talked.blank && !talked.able
            sourceComponent: Absent {
                chat: talked
                onChosen: write.take()
            }
        }
        Said {
            // the ground under a question reaches out beside the words
            anchors { fill: parent; leftMargin: talk.side - 14; rightMargin: talk.side - 14 }
            visible: talked.reachable && !talk.listing && !talked.blank
            chat: talked
        }
        Begin {
            anchors { fill: parent; leftMargin: talk.side; rightMargin: talk.side; topMargin: 24 }
            visible: talked.able && !talk.listing && talked.blank
            chat: talked
            onPicked: text => {
                write.text = text;
                write.take();
            }
            onPicture: write.album.choose(Hale.Words.likeThis)
        }
        Chats {
            anchors { fill: parent; leftMargin: talk.side; rightMargin: talk.side; topMargin: 8 }
            visible: talked.reachable && talk.listing
            chat: talked
            onPicked: {
                talk.listing = false;
                write.take();
            }
        }
    }

    Write {
        id: write
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: talk.side - 8; rightMargin: talk.side; bottomMargin: 10 }
        visible: talked.able
        chat: talked
        most: talk.height * 0.4
    }

    Rectangle {
        anchors { fill: parent; margins: 12 }
        visible: drop.containsDrag
        radius: Hale.Look.radius
        color: Hale.Look.faint(Hale.Look.sheet, 0.94)
        border { width: 2; color: Hale.Look.accent }
        Hale.Heading {
            anchors.centerIn: parent
            size: 22
            text: Hale.Words.dropHere
        }
    }
}
