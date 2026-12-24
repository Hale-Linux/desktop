/*
    Something Memo may not do alone. What touches the system is approved on a screen of its own that
    no program can reach; everything else is answered here.
*/
import QtQuick
import org.halelinux.desktop as Hale

Column {
    id: question

    required property var pending
    readonly property bool here: pending.where === "here"
    spacing: 10

    Rectangle {
        width: parent.width
        height: 1
        color: Hale.Look.hairline
    }
    Hale.Heading {
        width: parent.width
        size: 18
        lineHeight: 1.05
        wrapMode: Text.Wrap
        text: String(question.pending.title ?? "") || Hale.Words.proposal
    }
    Hale.Copy {
        width: parent.width
        visible: text !== ""
        size: 15
        wrapMode: Text.Wrap
        text: String(question.pending.text ?? "")
    }
    Flow {
        width: parent.width
        visible: !question.here
        spacing: 6
        Hale.Copy {
            height: 30
            verticalAlignment: Text.AlignVCenter
            size: 14
            text: Hale.Words.approveOn + "  "
        }
        Repeater {
            model: ["Ctrl", "Alt", "Shift", "Esc"]
            delegate: Hale.KeyCap {
                required property string modelData
                text: modelData
            }
        }
    }
    Item {
        width: parent.width
        height: 46
        // the main action stands on a line, as everywhere
        Hale.Block {
            id: yes
            anchors { left: parent.left; bottom: under.top }
            text: question.here ? Hale.Words.allow : Hale.Words.openApproval
            onTriggered: {
                if (question.here) {
                    Hale.Session.decide(String(question.pending.id ?? ""), true);
                } else {
                    Hale.Session.openApproval();
                }
            }
        }
        Hale.TextAction {
            anchors { left: yes.right; leftMargin: 24; verticalCenter: yes.verticalCenter }
            size: 16
            text: Hale.Words.giveUp
            onTriggered: Hale.Session.decide(String(question.pending.id ?? ""), false)
        }
        Hale.Horizon {
            id: under
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        }
    }
}
