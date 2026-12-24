/*
    What the search found, best first, and always as the last row the way to Memo.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: results

    required property Library library
    required property Pages pages
    // Whom the question goes to: the main assistant, or that of the last chat after "devam".
    readonly property var helper: Hale.Format.onward(typed) !== "" && Hale.Session.current.assistant
        ? Hale.Helpers.find(Hale.Session.assistants, Hale.Session.current.assistant) : Hale.Session.main
    readonly property string request: helper.name === "Memo" ? Hale.Words.askFor(typed) : Hale.Words.askOther(helper.name, typed)
    property string typed
    // -1: what Format.firstMark says, until somebody touched the arrow keys
    property int chosen: -1
    // Enter came before the results did
    property bool eager: false

    // what stands in the list, see Library.found()
    property var rows: []
    readonly property int count: rows.length
    readonly property bool onward: Hale.Format.onward(typed) !== ""
    readonly property bool sentence: Hale.Format.isSentence(typed) || onward
    // Nothing is there but the way to the software store.
    readonly property bool lacking: count > 0 && rows[0].store === true
    // Nothing was found so far, but the search goes on.
    readonly property bool unsure: count === 0 && (!library.fresh || library.searching)
    readonly property int mark: chosen >= 0 ? Math.min(chosen, count)
        : (lacking || onward) && Hale.Session.able ? count : Hale.Format.firstMark(typed, count, first)
    // the name of the best result if it is an application
    readonly property string first: count > 0 && rows[0].app !== "" ? rows[0].title : ""
    // for a screen reader, once the search has settled
    readonly property string spoken: library.searching || !library.fresh ? ""
        : mark < count ? [rows[mark].title, rows[mark].group].filter(part => part !== "").join(", ") : memo.title
    // How much room there is at most, and how much of it this takes. While the search goes on it
    // only grows, or the sheet would jump with every letter.
    property real most: 380
    readonly property real needed: (list.height > 0 ? list.height + 21 : 0) + memo.height
    readonly property bool settled: library.fresh && !library.searching
    property real taken: most
    onNeededChanged: fit()
    onSettledChanged: fit()
    onMostChanged: fit()

    function fit(): void {
        taken = typed === "" ? most : Hale.Format.room(taken, needed, most, settled);
    }

    signal opened
    signal asked(string text)
    signal followed
    signal setUp

    onTypedChanged: {
        chosen = -1;
        eager = false;
        if (typed === "") {
            rows = [];
            taken = most;
        }
    }

    function name(row: var): string {
        return [row.group, row.title, row.detail, row.url].join("\n");
    }

    // The marked row stays marked when better ones arrive above it.
    function read(): void {
        if (typed === "" || !library.fresh) {
            return;
        }
        const marked = chosen >= 0 && chosen < count ? name(rows[chosen]) : "";
        const next = library.found(typed, 7);
        const store = next.length === 0 && !library.searching && !sentence
            ? Hale.Ranking.store(typed, Hale.Words.inStore(typed), Hale.Words.store) : null;
        if (store) {
            next.push(store);
        }
        if (chosen >= count) {
            chosen = next.length;
        } else if (marked !== "") {
            const at = next.findIndex(row => name(row) === marked);
            chosen = at >= 0 ? at : Math.min(chosen, next.length);
        }
        rows = next;
        if (eager && !library.searching) {
            hurry();
        }
    }

    function hurry(): void {
        if (eager) {
            eager = false;
            trigger();
        }
    }

    // Enter came early: wait for all sources, but not for a slow one.
    Timer {
        running: results.eager && results.library.fresh
        interval: 400
        onTriggered: results.hurry()
    }

    function move(by: int): void {
        const all = count + 1;
        chosen = ((mark + by) % all + all) % all;
    }

    function trigger(): void {
        if (unsure || mark < count && !library.fresh) {
            eager = true;
        } else if (mark < count) {
            open(mark);
        } else {
            memo.triggered();
        }
    }

    function open(at: int): void {
        const row = rows[at];
        if (!row) {
            return;
        }
        if (row.open) {
            if (row.open()) {
                opened();
            }
            return;
        }
        if (row.source === null) {
            Qt.openUrlExternally(row.url);
            opened();
            return;
        }
        // gone when the search has moved on in this very moment
        const place = row.source?.index ?? -1;
        if (place < 0) {
            eager = true;
        } else if (library.results?.trigger(place, "", null)) {
            opened();
        }
    }

    Connections {
        target: results.library
        function onRefreshed(): void {
            Qt.callLater(results.read);
        }
        function onSearchingChanged(): void {
            Qt.callLater(results.read);
        }
    }

    component Found: Find {
        id: found

        required property int index
        required property var modelData

        width: parent?.width ?? 0
        // the name of the group stands once, above its first row
        group: index === 0 || results.rows[index - 1]?.group !== modelData.group ? modelData.group : ""
        lead: index === 0 ? 0 : 16
        title: modelData.title
        detail: Hale.Format.fold(modelData.detail) === Hale.Format.fold(modelData.title) ? "" : modelData.detail
        marked: index === results.mark
        verb: modelData.sum ? Hale.Words.copy : modelData.bare ? Hale.Words.doIt : Hale.Words.open
        onTriggered: results.open(index)

        Hale.AppMark {
            size: 28
            application: found.modelData.app
            icon: found.modelData.icon
            color: found.warm ? Hale.Look.text : Hale.Look.text2
            lively: found.warm
        }
    }

    Column {
        id: list
        anchors { left: parent.left; right: parent.right; top: parent.top }
        Accessible.role: Accessible.List
        Hale.Copy {
            // A sentence for Memo is not the name of anything.
            visible: results.lacking || results.count === 0 && !results.unsure && !(Hale.Session.able && results.sentence)
            x: 12
            height: Math.max(44, Hale.Look.type(40))
            verticalAlignment: Text.AlignVCenter
            color: Hale.Look.text3
            text: Hale.Words.nothing
        }
        Repeater {
            model: results.rows
            Found {}
        }
    }

    Rectangle {
        id: rule
        visible: list.height > 0
        anchors { left: parent.left; right: parent.right; bottom: memo.top; bottomMargin: 10 }
        height: 1
        color: Hale.Look.hairline
    }
    Find {
        id: memo

        // busy with something else, not set up, not there, or ready to be asked
        readonly property bool busy: Hale.Session.busy
        readonly property bool missing: Hale.Session.present && !Hale.Session.configured

        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        marked: results.mark >= results.count && (!results.unsure || results.sentence)
        title: busy ? Hale.Words.memoBusy
            : missing ? Hale.Words.setUpTitle
            : Hale.Session.able ? results.request : Hale.Words.absentTitle
        verb: busy ? Hale.Words.toMemo : missing ? Hale.Words.setUp : Hale.Session.able ? Hale.Words.ask : Hale.Words.show
        onTriggered: {
            if (busy) {
                results.followed();
            } else if (Hale.Session.able) {
                results.asked(results.typed);
            } else {
                // to the page that says why, and what can be done about it
                results.setUp();
            }
        }

        aside: aim
        Aim {
            id: aim
            parent: memo
            visible: Hale.Session.able && !memo.busy
            pages: results.pages
            typed: results.typed
        }
        Hale.Ring {
            anchors.centerIn: parent
            size: 20
            stroke: 1.6
            phase: memo.busy ? Hale.Session.phase : "idle"
            color: memo.warm ? Hale.Look.ring : Hale.Look.text2
        }
    }
}
