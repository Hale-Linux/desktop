/*
    What the search found, best first, and always as the last row the way to Memo.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: results

    required property Library library
    property string typed
    // -1: what Format.firstMark says, until somebody touched the arrow keys
    property int chosen: -1
    // Enter came before the results did
    property bool eager: false

    readonly property int count: list.count
    readonly property int mark: chosen >= 0 ? Math.min(chosen, count) : Hale.Format.firstMark(typed, count, first)
    // the name of the best result if it is an application
    property string first: ""
    signal opened
    signal asked(string text)
    signal followed
    signal setUp

    onTypedChanged: {
        chosen = -1;
        eager = false;
    }

    function move(by: int): void {
        const rows = count + 1;
        chosen = ((mark + by) % rows + rows) % rows;
        list.positionViewAtIndex(Math.min(chosen, count - 1), ListView.Contain);
    }

    function trigger(): void {
        if (mark >= count && count > 0 || !library.searching && count === 0) {
            memo.triggered();
        } else if (library.fresh) {
            open(mark);
        } else {
            eager = true;
        }
    }

    function open(row: int): void {
        if (library.results?.trigger(row, "", null)) {
            opened();
        }
    }

    function readFirst(): void {
        const best = list.count > 0 ? list.itemAtIndex(0) as Found : null;
        first = best && best.app !== "" ? best.title : "";
    }

    Connections {
        target: results.library
        function onRefreshed(): void {
            Qt.callLater(results.readFirst);
            if (results.eager) {
                results.eager = false;
                Qt.callLater(results.trigger);
            }
        }
    }

    component Found: Find {
        id: found

        required property int index
        required property var model
        readonly property string app: String(model.favoriteId ?? "")
        readonly property bool sum: model.decoration === "accessories-calculator"

        width: ListView.view?.width ?? 0
        // the name of the group stands once, beside its first row
        group: ListView.section !== ListView.previousSection ? ListView.section : ""
        title: String(model.display ?? "")
        detail: String(model.description ?? "")
        marked: index === results.mark
        verb: sum ? Hale.Words.copy : app !== "" || String(model.url ?? "") !== "" ? Hale.Words.open : Hale.Words.doIt
        onTriggered: results.open(index)

        Hale.AppMark {
            application: found.app
            icon: found.model.decoration
            color: found.warm ? Hale.Look.text : Hale.Look.text2
            lively: found.warm
        }
    }

    ListView {
        id: list
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: rule.top; bottomMargin: 12 }
        clip: contentHeight > height
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: false
        currentIndex: -1
        model: results.library.results
        section.property: "group"
        delegate: Found {}
        Accessible.role: Accessible.List
        onCountChanged: Qt.callLater(results.readFirst)
    }
    Hale.Copy {
        visible: list.count === 0 && !results.library.searching
        height: 40
        verticalAlignment: Text.AlignVCenter
        color: Hale.Look.text3
        text: Hale.Words.nothing
    }

    Rectangle {
        id: rule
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
        group: "Memo"
        able: Hale.Session.able || missing
        marked: results.mark >= results.count
        title: busy ? Hale.Words.memoBusy
            : missing ? Hale.Words.setUpTitle
            : Hale.Session.able ? Hale.Words.askFor(results.typed) : Hale.Words.absentTitle
        verb: busy ? Hale.Words.toMemo : missing ? Hale.Words.setUp : Hale.Words.ask
        onTriggered: {
            if (busy) {
                results.followed();
            } else if (missing) {
                results.setUp();
            } else if (able) {
                results.asked(results.typed);
            }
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
