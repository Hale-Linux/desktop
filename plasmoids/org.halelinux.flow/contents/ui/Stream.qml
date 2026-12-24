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
    property date now: new Date()
    property var events: []
    property bool failed: false
    property bool loaded: false
    property bool complete: false
    property bool asking: false
    readonly property int page: 40
    // with some air below the last entry
    readonly property real wanted: list.y + (events.length > 0 ? list.contentHeight : Math.max(96, note.height)) + 16
    signal leave

    onActiveChanged: if (active) {
        now = new Date();
        load();
    }
    Connections {
        target: Hale.Session
        enabled: stream.active
        function onFlowChanged(): void {
            soon.start();
        }
        function onPresentChanged(): void {
            stream.load();
        }
    }

    // While something is downloaded there is news many times a second.
    Timer {
        id: soon
        interval: 250
        onTriggered: if (stream.active) {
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
        const top = list.atYBeginning;
        events = next;
        rows.take(next);
        if (top) {
            list.positionViewAtBeginning();
        }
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
        text: stream.dated(stream.now)
    }

    // The times stand in a column as wide as the longest one of this locale.
    Hale.Copy {
        id: longest
        visible: false
        size: 15
        text: [10, 22].map(hour => Qt.locale().toString(new Date(2026, 0, 1, hour, 58), Qt.locale().timeFormat(Locale.ShortFormat))).join("\n")
    }

    ListView {
        id: list
        objectName: "list"

        anchors { left: parent.left; right: parent.right; top: title.bottom; topMargin: 18; bottom: parent.bottom }
        focus: true
        clip: contentHeight > height
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        spacing: 21
        model: Events {
            id: rows
        }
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
            required property string text
            width: ListView.view.width
            event: Hale.Format.parse(text, {})
            column: Math.ceil(longest.implicitWidth) + 20
            day: {
                const before = stream.events[index - 1]?.time ?? stream.now.getTime();
                return Hale.Format.daysBetween(event.time, before) === 0 ? "" : stream.dayName(event.time, stream.now);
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

    // where the list goes on below
    Rectangle {
        anchors { left: list.left; right: list.right; top: list.bottom }
        visible: list.interactive && list.visibleArea.yPosition + list.visibleArea.heightRatio < 0.99
        height: 1
        color: Hale.Look.hairline
    }

    function dated(day: date): string {
        return Qt.locale().toString(day, Hale.Format.dayPattern(Qt.locale().dateFormat(Locale.LongFormat)));
    }

    function dayName(time: real, now: date): string {
        switch (Hale.Format.daysBetween(time, now)) {
        case 0:
            return Hale.Words.today;
        case 1:
            return Hale.Words.yesterday;
        default:
            return dated(new Date(time));
        }
    }

    Column {
        id: note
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
