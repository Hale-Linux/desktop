/*
    What stands on the paper of the side panel: the name of the chat, what was said or the list of
    chats, and the line one writes on.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

FocusScope {
    id: talk

    // the list of chats is a page of its own
    property bool listing: false
    readonly property int side: 20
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
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: talk.side; rightMargin: talk.side - 6; topMargin: 14 }
        height: 36

        Sign {
            id: home
            visible: talk.listing
            drawing: "left"
            solid: true
            text: Hale.Words.back
            onTriggered: talk.back()
        }
        Hale.Heading {
            id: name
            anchors { left: parent.left; leftMargin: home.visible ? home.width + 12 : 0; right: ways.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            size: 18
            elide: Text.ElideRight
            text: talk.listing ? Hale.Words.chats : talked.blank ? Hale.Words.newChat : talked.title || Hale.Words.newChat
        }
        Row {
            id: ways
            anchors.right: parent.right
            spacing: 6
            Sign {
                drawing: "plus"
                solid: true
                visible: talked.reachable && (talk.listing || !talked.blank)
                text: Hale.Words.newChat
                onTriggered: talk.fresh()
            }
            Sign {
                drawing: "list"
                solid: true
                visible: talked.reachable && !talk.listing && talked.list.length > 0
                text: Hale.Words.chats
                onTriggered: talk.listing = true
            }
            Sign {
                drawing: "close"
                text: Hale.Words.close
                onTriggered: talk.leave()
            }
        }
    }
    Rectangle {
        id: rule
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 12; leftMargin: talk.side; rightMargin: talk.side }
        height: 1
        color: Hale.Look.hairline
    }

    Item {
        id: middle
        anchors { left: parent.left; right: parent.right; top: rule.bottom; bottom: write.visible ? write.top : lost.visible ? lost.top : parent.bottom; bottomMargin: 12 }

        Loader {
            anchors { fill: parent; leftMargin: talk.side; rightMargin: talk.side }
            active: !talked.reachable || !talk.listing && talked.blank && !talked.able
            sourceComponent: Absent {
                chat: talked
                onChosen: write.take()
                onAway: talk.leave()
            }
        }
        Said {
            // a short chat begins at the top, a long one shows its end
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: talk.side; rightMargin: talk.side }
            height: Math.min(parent.height, Math.max(60, contentHeight))
            visible: talked.reachable && !talk.listing && !talked.blank
            chat: talked
            onElsewhere: Hale.Session.openChat(talked.at, () => talk.leave(), talked.say)
        }
        Begin {
            anchors { fill: parent; leftMargin: talk.side; rightMargin: talk.side }
            visible: talked.able && !talk.listing && talked.blank
            chat: talked
            onPicked: text => {
                write.text = text;
                write.take();
            }
            onPicture: write.album.choose(Hale.Words.likeThis)
        }
        Chats {
            anchors { fill: parent; leftMargin: talk.side - 8; rightMargin: talk.side - 8; topMargin: 8 }
            visible: talked.reachable && talk.listing
            chat: talked
            onPicked: {
                talk.listing = false;
                write.take();
            }
        }
    }

    // the chat is there to read, but whom it is with cannot answer
    Column {
        id: lost
        visible: talked.reachable && !talked.able && !talk.listing && !talked.blank
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: talk.side }
        spacing: 12
        Hale.Copy {
            width: parent.width
            wrapMode: Text.Wrap
            size: 15
            text: talked.who.id !== "memo" ? Hale.Words.notReady(talked.who.name) : Hale.Session.present && !Hale.Session.configured ? Hale.Words.setUpShort : Hale.Words.absentShort
        }
        Hale.Block {
            visible: talked.who.id === "memo" && Hale.Session.present && !Hale.Session.configured
            text: Hale.Words.setUp
            onTriggered: Hale.Session.openAssistant(() => talk.leave(), () => talked.trouble = Hale.Words.notOpened)
        }
        Hale.Copy {
            width: parent.width
            visible: text !== ""
            wrapMode: Text.Wrap
            size: 14
            color: Hale.Look.red
            text: talked.trouble
        }
    }

    Write {
        id: write
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: talk.side - 6; rightMargin: talk.side - 6; bottomMargin: 14 }
        visible: talked.able && !talk.listing
        onAway: talk.leave()
        chat: talked
        most: talk.height * 0.4
    }

    Rectangle {
        anchors { fill: parent; margins: 12 }
        visible: drop.containsDrag
        radius: Hale.Look.soft
        color: Hale.Look.faint(Hale.Look.sheet, 0.94)
        border { width: 2; color: Hale.Look.accent }
        Hale.Heading {
            anchors.centerIn: parent
            size: 22
            text: Hale.Words.dropHere
        }
    }
}
