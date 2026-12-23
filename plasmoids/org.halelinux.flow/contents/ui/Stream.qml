/*
    The stream: today first, older days below. Up and down move between the entries, Enter does
    what the entry offers.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

FocusScope {
    id: stream

    // loads and listens only while the sheet is open
    property bool active: false
    property var events: []
    property bool failed: false
    property bool loaded: false
    property bool complete: false
    property bool asking: false
    property string shown: ""
    readonly property int page: 40
    readonly property real wanted: list.y + (events.length > 0 ? list.contentHeight + 14 : 220)
    signal leave

    onActiveChanged: if (active) {
        load();
    }
    Connections {
        target: Hale.Session
        enabled: stream.active
        function onFlowChanged(): void {
            stream.load();
        }
        function onPresentChanged(): void {
            stream.load();
        }
    }

    // Reads again what is on the page, so a change anywhere in it shows.
    function load(): void {
        if (!Hale.Session.present) {
            loaded = true;
            failed = true;
            return;
        }
        const limit = Math.max(page, Math.min(events.length, 200));
        Hale.Session.flow(limit, 0, found => {
            loaded = true;
            failed = false;
            complete = found.length < limit;
            show(found.filter(isEvent));
        }, () => {
            loaded = true;
            failed = true;
        });
    }

    function more(): void {
        if (complete || asking || events.length === 0) {
            return;
        }
        asking = true;
        Hale.Session.flow(page, events[events.length - 1].time, found => {
            asking = false;
            complete = found.length < page;
            const known = new Set(events.map(event => event.id));
            show(events.concat(found.filter(event => isEvent(event) && !known.has(event.id))));
        }, () => asking = false);
    }

    function isEvent(event: var): bool {
        return event !== null && typeof event === "object" && typeof event.id === "string" && Number.isFinite(event.time);
    }

    function show(next: var): void {
        const text = JSON.stringify(next);
        if (text === shown) {
            return;
        }
        const at = list.contentY, row = list.currentIndex;
        shown = text;
        events = next;
        list.currentIndex = Math.min(row, next.length - 1);
        list.contentY = Math.max(0, Math.min(at, list.contentHeight - list.height));
    }

    Keys.onEscapePressed: leave()

    Hale.Heading {
        id: title
        size: 26
        text: Hale.Words.flow
    }
    Hale.Copy {
        anchors { right: parent.right; baseline: title.baseline }
        size: 15
        color: Hale.Look.text3
        text: Qt.locale().toString(new Date(), Hale.Format.dayMonthPattern(Qt.locale().dateFormat(Locale.LongFormat)) + " dddd")
    }

    ListView {
        id: list

        anchors { left: parent.left; right: parent.right; top: title.bottom; topMargin: 18; bottom: parent.bottom }
        focus: true
        clip: contentHeight > height
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        spacing: 21
        model: stream.events
        currentIndex: -1
        highlightMoveDuration: Hale.Look.quick
        cacheBuffer: 400
        onAtYEndChanged: if (atYEnd) {
            stream.more();
        }
        Keys.onReturnPressed: (currentItem as Entry)?.act()
        Keys.onEnterPressed: (currentItem as Entry)?.act()

        Accessible.role: Accessible.List
        Accessible.name: Hale.Words.flow

        delegate: Entry {
            required property int index
            required property var modelData
            width: ListView.view.width
            event: modelData
            day: {
                const before = index > 0 ? stream.events[index - 1].time : Date.now();
                const gap = Hale.Format.daysBetween(modelData.time, before);
                return gap === 0 ? "" : stream.dayName(modelData.time);
            }
            first: index === 0
            marked: ListView.isCurrentItem && ListView.view.activeFocus
        }

        Rectangle {
            visible: list.interactive
            parent: list
            anchors { right: parent.right; rightMargin: -14 }
            width: 2
            radius: 1
            color: Hale.Look.border
            y: list.height * list.visibleArea.yPosition
            height: Math.max(24, list.height * list.visibleArea.heightRatio)
        }
    }

    function dayName(time: real): string {
        switch (Hale.Format.daysBetween(time, Date.now())) {
        case 0:
            return Hale.Words.today;
        case 1:
            return Hale.Words.yesterday;
        default:
            return Qt.locale().toString(new Date(time), Hale.Format.dayMonthPattern(Qt.locale().dateFormat(Locale.LongFormat)) + " dddd");
        }
    }

    Column {
        visible: stream.loaded && (stream.failed || stream.events.length === 0)
        anchors { left: parent.left; right: parent.right; top: title.bottom; topMargin: 18 }
        spacing: 6

        Hale.Copy {
            width: parent.width
            wrapMode: Text.Wrap
            weight: Font.DemiBold
            color: Hale.Look.text
            text: stream.failed ? Hale.Words.flowAbsent : Hale.Words.flowEmpty
        }
        Hale.Copy {
            width: parent.width
            wrapMode: Text.Wrap
            size: 15
            text: stream.failed ? Hale.Words.flowAbsentText : Hale.Words.flowEmptyText
        }
    }
}
