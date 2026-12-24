/*
    The line of the open field: the ring at its left end, the text, and at the right end the
    applications or the main action of the page. While the sheet rises everything slides from its
    place in the closed field to the one here.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: line

    required property Field field
    property alias text: input.text
    readonly property alias writer: input
    readonly property alias block: block
    readonly property real way: field.rise
    // The closed field as seen from the paper. It moves when applications come and go, so it is
    // measured again on the way.
    property real restX: 0
    property real restEnd: 0
    onWayChanged: measure()
    onMoved: touched()
    readonly property bool request: field.shown === "request"
    // what Memo asks inside the session, or the way to set it up
    readonly property string main: field.shown === "setup" && Hale.Session.present && !Hale.Session.configured ? Hale.Words.setUp
        : request && Hale.Session.phase === "waiting" && field.here ? Hale.Words.allow : ""
    // a key was pressed, the mark moved, or a text arrived
    signal touched
    signal moved(int dx, int dy)
    signal entered
    signal decided(bool allow)
    signal setUp

    function measure(): void {
        restX = field.rest.mapToItem(null, 0, 0).x + (field.rest.Window.window?.x ?? field.area.x) - field.place.x - field.shade;
        restEnd = restX + field.rest.width;
    }

    function between(from: real, to: real): real {
        return Math.round(from + (to - from) * way);
    }

    // from the coordinates of the strip to those of this line, which ends where the paper does
    readonly property real whole: height + Hale.Look.below
    readonly property real shift: Hale.Look.above ? Hale.Look.below : 0

    function take(): void {
        input.forceActiveFocus(Qt.ActiveWindowFocusReason);
    }

    function clear(): void {
        input.clear();
    }

    function append(text: string): void {
        input.insert(input.length, text);
    }

    // The keyboard stays in the text while the mark moves, so it has to be said where the mark is.
    function say(text: string): void {
        if (text !== "") {
            input.Accessible.announce(text);
        }
    }

    Hale.Horizon {
        id: horizon
        x: line.between(line.restX + ring.width / 2, 38 + ring.width / 2)
        width: line.between(line.restEnd, line.width) - x
        y: Hale.Look.lineY(line.whole, height) - line.shift
    }
    Hale.Ring {
        id: ring
        x: line.between(line.restX, 38)
        y: Hale.Look.ringY(line.whole) - line.shift
        phase: Hale.Session.phase
    }

    Item {
        id: place
        // a little room before the hint for the caret; a long text ends where a short one begins
        readonly property int margin: input.text === "" ? 10 : 2
        x: line.between(line.restX + 48, line.field.left) - margin
        width: (no.visible ? no.x : block.visible ? block.x : apps.x) - x - 24
        height: Math.max(32, guide.implicitHeight)
        y: Hale.Look.wordY(line.whole, guide.baselineOffset) - line.shift
        clip: true

        Hale.Copy {
            id: guide
            onStrip: true
            x: place.margin
            width: place.width - x
            visible: input.text === "" && input.preeditText === ""
            elide: Text.ElideRight
            color: line.request && Hale.Session.busy ? Hale.Look.text : Hale.Look.text3
            text: !line.request ? line.field.cursor.meaning || (line.field.pages.picked && line.field.pages.goesOn ? line.field.pages.aim("") : Hale.Session.able ? Hale.Words.hint : Hale.Words.hintAlone)
                : Hale.Session.busy ? Hale.Session.word : Hale.Words.next
            Accessible.ignored: true
        }
        TextInput {
            id: input
            x: place.margin
            width: place.width - x
            focus: true
            activeFocusOnTab: false
            maximumLength: 8000
            color: Hale.Look.text
            selectionColor: Hale.Look.selection
            selectedTextColor: Hale.Look.text
            font.family: Hale.Look.textFont
            font.pixelSize: guide.font.pixelSize
            selectByMouse: true
            cursorDelegate: Rectangle {
                visible: (input.activeFocus || line.field.quiet) && line.way > 0.5
                width: 2
                height: 22
                color: Hale.Look.accent
                transform: Translate { x: input.text === "" ? -8 : 0; y: -1 }
            }
            Accessible.role: Accessible.EditableText
            Accessible.name: Hale.Words.field
            Accessible.description: guide.visible ? guide.text : ""

            onTextChanged: line.touched()
            Keys.onPressed: event => {
                event.accepted = false;
                line.touched();
            }
            Keys.onUpPressed: line.moved(0, -1)
            Keys.onDownPressed: line.moved(0, 1)
            Keys.onLeftPressed: event => line.sideways(event, -1)
            Keys.onRightPressed: event => line.sideways(event, 1)
            Keys.onTabPressed: line.moved(1, 0)
            Keys.onBacktabPressed: line.moved(-1, 0)
            Keys.onReturnPressed: line.entered()
            Keys.onEnterPressed: line.entered()
        }
    }

    // The arrows move the caret while there is text, and the mark while there is none.
    function sideways(event: var, dx: int): void {
        event.accepted = input.text === "";
        if (event.accepted) {
            moved(dx, 0);
        }
    }

    Apps {
        id: apps
        x: line.between(line.restEnd - 8, line.width - line.field.right) - width
        y: Hale.Look.markY(line.whole, height) - line.shift
        visible: !block.visible
        tasks: line.field.tasks
        most: line.width * 0.5
    }
    Hale.Block {
        id: block
        readonly property bool markable: true
        visible: line.main !== ""
        marked: line.field.cursor.at === this
        hangs: Hale.Look.above
        anchors { right: parent.right; rightMargin: line.field.right }
        y: hangs ? horizon.y + horizon.height : horizon.y - height
        activeFocusOnTab: false
        text: line.main
        onTriggered: {
            if (line.field.shown === "setup") {
                line.setUp();
            } else {
                line.decided(true);
            }
        }
    }
    Door {
        id: no
        cursor: line.field.cursor
        visible: block.visible && line.request
        anchors { right: block.left; rightMargin: 28 }
        y: Hale.Look.wordY(line.whole, baselineOffset) - line.shift
        size: 16
        text: Hale.Words.giveUp
        onTriggered: line.decided(false)
    }
}
