/*
    One thing that happened: when, what, how it ended, and the one thing that can be done about it.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: entry

    required property var event
    // where the titles begin, right of the times
    property real column: 60
    // the name of the day, for the first entry of an older one
    property string day: ""
    property bool first: false
    property bool marked: false
    // what became of a click: "undoing", "not undone" or "not retried"
    property string answer: ""

    readonly property string outcome: String(event.state ?? "done")
    readonly property string phase: ({ running: "working", waiting: "waiting", failed: "failed" })[outcome] ?? ""
    readonly property string detail: Hale.Words.pick(event.detail)
    readonly property string title: Hale.Words.pick(event.title)
    // stop, approve, retry, undo or ""
    readonly property string offer: answer === "undoing" ? ""
        : outcome === "running" ? "stop"
        : outcome === "waiting" ? "approve"
        : outcome === "failed" || outcome === "refused" ? "retry"
        : outcome === "done" && event.undo === "yes" ? "undo" : ""
    readonly property string note: offer !== "" ? ""
        : answer === "undoing" ? Hale.Words.undoing
        : outcome === "undone" || event.undo === "done" ? Hale.Words.undone
        : outcome === "done" && event.undo === "no" ? Hale.Words.cannotUndo : ""

    implicitHeight: body.y + body.height
    Accessible.role: Accessible.ListItem
    Accessible.name: [time.text + ", " + title, said().replace(/<[^>]*>/g, ""), asker.text].filter(part => part !== "").join(". ")

    function act(): void {
        switch (offer) {
        case "stop":
            Hale.Session.cancel(event.id);
            break;
        case "approve":
            Hale.Session.openApproval();
            break;
        case "retry":
            answer = "";
            Hale.Session.retry(event.id, () => entry.answer = "not retried");
            break;
        case "undo":
            answer = "undoing";
            Hale.Session.undo(event.id, () => entry.answer = "", () => entry.answer = "not undone");
            break;
        }
    }

    Item {
        id: heading
        visible: entry.day !== ""
        height: visible ? label.y + label.height + 14 : 0
        Hale.Copy {
            id: label
            y: entry.first ? 0 : 8
            size: 14
            weight: Font.Medium
            color: Hale.Look.text3
            text: entry.day
        }
    }

    Item {
        id: body
        y: heading.height
        width: parent.width
        height: Math.max(asker.visible ? asker.y + asker.height : result.y + result.height, action.y + action.height - 4)

        Hale.Copy {
            id: time
            size: 15
            color: Hale.Look.text3
            anchors.baseline: name.baseline
            text: Qt.locale().toString(new Date(entry.event.time), Qt.locale().timeFormat(Locale.ShortFormat))
        }
        Hale.Copy {
            id: name
            x: entry.column
            width: parent.width - x
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            weight: Font.DemiBold
            color: Hale.Look.text
            text: entry.title
        }
        Hale.Ring {
            id: ring
            visible: entry.phase !== ""
            x: entry.column
            y: result.y
            size: 20
            stroke: 1.6
            phase: entry.phase === "" ? "idle" : entry.phase
            color: entry.phase === "failed" ? Hale.Look.red : Hale.Look.ring
        }
        // The first line makes room for the ring, the others begin at the edge.
        Text {
            id: result
            anchors { left: name.left; top: name.bottom; topMargin: 3 }
            width: parent.width - entry.column - (action.visible ? action.width + 20 : note.visible ? note.width + 20 : 0)
            wrapMode: Text.Wrap
            maximumLineCount: 4
            elide: Text.ElideRight
            textFormat: Text.StyledText
            color: Hale.Look.text2
            font.family: Hale.Look.textFont
            font.pixelSize: Hale.Look.type(15)
            lineHeight: 1.2
            text: (ring.visible ? "<img src='" + Qt.resolvedUrl("space.svg") + "' width='28' height='1'>" : "") + entry.said()
            Accessible.ignored: true
        }
        Hale.Copy {
            id: asker
            visible: text !== ""
            anchors { left: name.left; right: parent.right; top: result.bottom; topMargin: 3 }
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 4
            elide: Text.ElideRight
            size: 14
            lineHeight: 1.2
            color: Hale.Look.text3
            text: Hale.Words.askedBy(entry.event.asked)
        }
        Hale.TextAction {
            id: action
            visible: entry.offer !== ""
            anchors { right: parent.right; baseline: result.baseline }
            marked: activeFocus || entry.marked
            text: ({ stop: Hale.Words.stop, approve: Hale.Words.toApproval, retry: Hale.Words.retry, undo: Hale.Words.undo })[entry.offer] ?? ""
            onTriggered: entry.act()
        }
        Hale.Copy {
            id: note
            visible: entry.note !== ""
            anchors { right: parent.right; baseline: result.baseline }
            size: 15
            color: Hale.Look.text3
            text: entry.note
        }
    }

    // How it goes or how it ended, as styled text: only the word for a failure has a colour. What
    // the service tells is a whole sentence.
    function said(): string {
        const plain = text => String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/\n/g, " ");
        const red = text => "<font color='" + Hale.Look.red + "'>" + plain(text) + "</font>";
        if (answer.startsWith("not")) {
            return red(answer === "not undone" ? Hale.Words.notUndone : Hale.Words.notRetried) + " " + plain(Hale.Words.asBefore);
        }
        switch (outcome) {
        case "running": {
            const sentence = detail || Hale.Words.runs + ".", part = Number(event.progress?.part);
            return plain(part > 0 && part <= 1 ? sentence.replace(/\.$/, "") + ", " + Hale.Words.percent(part) + "." : sentence);
        }
        case "waiting":
            return plain(detail || Hale.Words.waitsForYou + ".");
        case "failed": {
            const why = detail.startsWith(Hale.Words.failed) ? detail.slice(Hale.Words.failed.length).replace(/^[.:,\s]+/, "") : detail;
            return red(Hale.Words.failed + ".") + (why !== "" ? " " + plain(why) : "");
        }
        case "refused":
            return plain(detail || Hale.Words.refused);
        default:
            return plain(detail);
        }
    }
}
