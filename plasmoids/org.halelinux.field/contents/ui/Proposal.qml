/*
    Something Memo may not do alone. What touches the system is approved on a screen of its own that
    no program can reach, so here are only the keys that lead there. A question that stays inside the
    session is answered at the end of the page, see Field.qml.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: proposal

    required property var pending
    // answered here, not on the system screen
    required property bool here
    required property Cursor cursor

    implicitHeight: here ? words.y + words.height : ways.y + ways.height

    Rectangle {
        width: parent.width
        height: 1
        color: Hale.Look.hairline
    }
    Hale.Heading {
        id: title
        y: 24
        width: parent.width
        size: 22
        wrapMode: Text.Wrap
        text: String(proposal.pending.title ?? "") || Hale.Words.proposal
    }
    Hale.Copy {
        id: words
        anchors { top: title.bottom; topMargin: 8 }
        width: Math.min(parent.width, 640)
        wrapMode: Text.Wrap
        text: String(proposal.pending.text ?? "")
    }
    Item {
        id: ways
        visible: !proposal.here
        anchors { top: words.bottom; topMargin: 20 }
        width: parent.width
        height: 32

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7
            Hale.Copy {
                anchors.verticalCenter: parent.verticalCenter
                rightPadding: 7
                color: Hale.Look.text
                text: Hale.Words.approveOn
            }
            Repeater {
                model: ["Ctrl", "Alt", "Shift", "Esc"]
                delegate: Hale.KeyCap {
                    required property string modelData
                    text: modelData
                }
            }
        }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 28
            Door {
                cursor: proposal.cursor
                size: 16
                text: Hale.Words.openApproval
                onTriggered: Hale.Session.openApproval()
            }
            Door {
                cursor: proposal.cursor
                size: 16
                text: Hale.Words.giveUp
                onTriggered: Hale.Session.decide(String(proposal.pending.id ?? ""), false)
            }
        }
    }
}
