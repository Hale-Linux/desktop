/*
    The open field: it lies over the closed one, in the same place and of the same size, and beside it
    the applications.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: line

    required property Field field
    property alias text: input.text
    readonly property alias writer: input
    readonly property real way: field.rise
    // The closed field as seen from here. It moves when applications come and go, so it is
    // measured again on the way.
    property real restX: 0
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

    function measure(): void {
        restX = field.rest.mapToItem(null, 0, 0).x + (field.rest.Window.window?.x ?? field.area.x) - field.place.x;
    }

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

    Pill {
        id: pill
        x: Math.round(line.restX)
        anchors.verticalCenter: parent.verticalCenter
        width: line.field.rest.place.width
        lit: true
    }

    Item {
        id: place
        // a little room before the hint for the caret; a long text ends where a short one begins
        readonly property int margin: input.text === "" ? 10 : 2
        x: pill.x + pill.inset - margin
        width: pill.width - pill.inset + margin - 14
        height: Math.max(28, guide.implicitHeight)
        anchors.verticalCenter: parent.verticalCenter
        clip: true

        Hale.Copy {
            id: guide
            onStrip: true
            x: place.margin
            anchors.verticalCenter: parent.verticalCenter
            width: place.width - x
            visible: input.text === "" && input.preeditText === ""
            elide: Text.ElideRight
            color: line.request && Hale.Session.busy ? Hale.Look.text : Hale.Look.text3
            text: !line.request ? line.field.cursor.meaning || (line.field.pages.picked && line.field.pages.goesOn ? line.field.pages.aim("") : line.field.rest.hint)
                : Hale.Session.busy ? Hale.Session.word : Hale.Words.next
            Accessible.ignored: true
        }
        TextInput {
            id: input
            x: place.margin
            anchors.verticalCenter: parent.verticalCenter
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
                height: 20
                color: Hale.Look.accent
                transform: Translate { x: input.text === "" ? -4 : 0 }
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
        x: pill.x + pill.width + line.field.rest.gap
        anchors.verticalCenter: parent.verticalCenter
        tasks: line.field.tasks
        most: line.field.rest.most - line.field.rest.gap - pill.width
    }
}
