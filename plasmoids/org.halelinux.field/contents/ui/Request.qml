/*
    What was asked, what Memo did about it, what it needs, and its answer.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Hale.Rolls {
    id: page

    required property Cursor cursor
    required property Pages pages
    readonly property var request: Hale.Session.current
    // "" until the service has answered
    readonly property string state_: String(request.state ?? "")
    readonly property bool running: state_ === "working" || state_ === "waiting"
    readonly property var pending: request.pending ?? null
    // answered in this sheet, or on the screen of the system
    readonly property bool here: pending !== null && pending.where === "here"
    // for a screen reader
    readonly property string spoken: shut ? Hale.Words.notOpened : trouble !== "" ? trouble
        : pending !== null ? [Hale.Session.word, pending.title, pending.text].join(". ")
        : running ? Hale.Session.word : Hale.Marks.plain(answer)
    readonly property string answer: String(request.answer ?? "")
    // what this request changed and what can be taken back
    property var changes: []
    property string outcome: ""
    // the question did not reach Memo
    property string trouble: ""
    // Memo's window did not come
    property bool shut: false

    readonly property bool finished: !running && String(request.id ?? "") !== ""

    onAnswerChanged: follow()
    onFinishedChanged: begin()
    readonly property string which: String(request.id ?? "")
    onWhichChanged: begin()

    // New words stay in sight, unless somebody scrolled up to read.
    function follow(): void {
        if (atEnd) {
            Qt.callLater(() => contentY = Math.max(0, contentHeight - height));
        }
    }

    function begin(): void {
        outcome = "";
        changes = [];
        findChanges();
    }

    function findChanges(): void {
        if (!finished || outcome !== "") {
            return;
        }
        const id = request.id, ask = request.ask;
        Hale.Session.flow(12, 0, events => {
            if (page.request.id === id && page.outcome === "") {
                page.changes = events.filter(event => event.actor === "memo" && event.undo === "yes"
                    && event.state === "done" && event.reason === ask);
            }
        }, () => {});
    }

    // Everything the request did goes back, the last thing first.
    function undo(): void {
        const next = changes[0];
        outcome = Hale.Words.undoing;
        Hale.Session.undo(next.id, () => {
            changes = changes.slice(1);
            if (changes.length > 0) {
                undo();
            } else {
                outcome = Hale.Words.undone;
            }
        }, () => outcome = Hale.Words.notUndone + " " + Hale.Words.asBefore);
    }

    Connections {
        target: Hale.Session
        function onFlowChanged(): void {
            soon.start();
        }
    }
    Timer {
        id: soon
        interval: 250
        onTriggered: page.findChanges()
    }

    Column {
        width: page.width

        Hale.Heading {
            width: parent.width
            // a question of a few words is a title, a long one is a text
            size: text.length <= 44 ? 32 : text.length <= 110 ? 26 : 22
            wrapMode: Text.Wrap
            maximumLineCount: 5
            elide: Text.ElideRight
            text: String(page.request.ask ?? "")
        }
        Item { width: 1; height: steps.visible ? 22 : 0 }
        Steps {
            id: steps
            width: parent.width
            visible: rows.length > 0
            list: Array.from(page.request.steps ?? [])
            thinking: page.running && page.pending === null && page.answer === "" && !list.some(step => step.state === "working")
            stoppable: page.running && page.pending === null && page.trouble === "" && String(page.request.id ?? "") !== ""
            cursor: page.cursor
            onStopped: Hale.Session.cancel(String(page.request.id))
        }

        Item { width: 1; height: prose.visible ? 22 : 0 }
        Hale.Markdown {
            id: prose
            width: Math.min(parent.width, 660)
            visible: source !== ""
            source: page.trouble || page.answer
        }

        Item { width: 1; height: proposal.visible ? 26 : 0 }
        Proposal {
            id: proposal
            width: parent.width
            visible: page.pending !== null
            pending: page.pending ?? {}
            here: page.here
            cursor: page.cursor
        }

        Item { width: 1; height: after.visible ? 18 : 0 }
        Row {
            id: after
            visible: page.finished || page.trouble !== ""
            spacing: 28
            Door {
                cursor: page.cursor
                visible: page.changes.length > 0 && page.outcome === ""
                size: 16
                text: Hale.Words.undo
                onTriggered: page.undo()
            }
            Door {
                cursor: page.cursor
                visible: page.state_ === "failed" || page.trouble !== ""
                size: 16
                text: Hale.Words.retry
                onTriggered: page.askAgain(String(page.request.ask ?? ""))
            }
            Door {
                cursor: page.cursor
                visible: page.trouble === "" && Hale.Session.present
                size: 16
                text: Hale.Words.inMemo
                onTriggered: page.openMemo()
            }
            Aim {
                visible: page.finished && page.trouble === "" && Hale.Session.able
                size: 15
                pages: page.pages
            }
            Hale.Copy {
                visible: page.outcome !== ""
                color: Hale.Look.text3
                topPadding: 4
                text: page.outcome
            }
        }
        Hale.Copy {
            width: Math.min(page.width, 640)
            visible: page.shut
            topPadding: 14
            wrapMode: Text.Wrap
            color: Hale.Look.red
            text: Hale.Words.notOpened
        }
    }

    signal askAgain(string text)
    signal openMemo
}
