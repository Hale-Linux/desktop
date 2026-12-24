/*
    The sheet of the field: applications at first, what the search finds while one types, and Memo's
    work once it was asked. The line below it with the ring and the text is the one of the strip.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

Hale.Sheet {
    id: sheet

    required property PlasmoidItem applet
    required property TaskManager.TasksModel tasks
    // the closed field in the strip, where the line comes from and goes back to
    required property Item rest

    // the results lie over the page while something is typed
    readonly property Pages pages: Pages {
        onLeave: sheet.close()
    }
    readonly property string typed: line.text.trim()
    readonly property string shown: typed !== "" ? "results" : pages.at
    // a question that is answered here and not on the screen of the system
    readonly property bool here: shown === "request" && ((body.item as Request)?.here ?? false)
    readonly property string spoken: !wanted ? "" : typed !== "" ? results.spoken
        : shown === "setup" ? (body.item as SetUp)?.spoken ?? ""
        : cursor.at ? cursor.at.Accessible.name : (body.item as Request)?.spoken ?? ""
    readonly property bool listing: ["start", "index", "results"].includes(shown)

    // where things stand in the paper
    readonly property int left: 88
    readonly property int right: 36
    readonly property int top: listing ? 26 : 36
    // from the last thing on the paper down to the line
    readonly property int gap: 74

    // what the page with the applications may take
    readonly property int roomy: Math.max(560, Hale.Look.type(520))
    paperWidth: Math.min(Math.max(Hale.Look.type(840), rest.width + 38 + 36), area.width - 48)
    paperHeight: shown === "index" ? Hale.Look.type(640) : shown === "results" ? top + results.taken + gap
        : listing ? Math.max(260, Math.min(roomy, top + (body.item?.implicitHeight ?? 0) + 27 + doors.implicitHeight + gap)) : Math.max(240, top + (body.item?.implicitHeight ?? 0) + gap)

    function append(text: string): void {
        line.append(text);
    }

    // For a text that comes as a whole each time, and can come late: what was typed here meanwhile
    // belongs behind it.
    property string brought: ""
    function bring(text: string): void {
        if (text.startsWith(brought) && line.text.startsWith(brought)) {
            line.text = text + line.text.slice(brought.length);
            brought = text;
        }
    }

    function ask(text: string): void {
        pages.ask(text);
        line.clear();
    }

    // Enter led here, and there is one thing to do: it is marked, so Enter leads on.
    function explain(): void {
        pages.at = "setup";
        line.clear();
        if (line.main !== "") {
            cursor.go(line.block);
        }
    }

    onOpened: {
        brought = "";
        line.clear();
        line.measure();
        pages.begin();
        library.look();
        line.take();
    }
    onClosed: {
        line.clear();
        cursor.at = null;
        pages.end();
    }
    onSpokenChanged: line.say(spoken)
    // Somebody types on the desktop. The keyboard changes hands in the first pause.
    onQuietChanged: {
        if (quiet) {
            Hale.Typing.pass(applet.Screen.name, [line.writer, mainItem]);
        } else {
            Hale.Typing.rest();
        }
    }
    Timer {
        id: pause
        running: sheet.quiet
        interval: 400
        onTriggered: sheet.takeKeyboard()
    }
    Connections {
        target: Hale.Typing
        enabled: sheet.quiet
        function onLeft(): void {
            sheet.close();
        }
    }
    // Typing goes into the field from everywhere.
    onKeyPressed: event => {
        if (event.key === Qt.Key_Escape && line.text !== "") {
            line.clear();
            event.accepted = true;
        } else if (event.key === Qt.Key_Menu || event.key === Qt.Key_F10 && event.modifiers & Qt.ShiftModifier) {
            event.accepted = cursor.showMenu();
        } else if (event.text !== "" && event.text >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            line.take();
            line.append(event.text);
            event.accepted = true;
        }
    }

    readonly property Library library: Library {
        applet: sheet.applet
        typed: sheet.typed
        onRewritten: text => line.text = text
    }
    readonly property Cursor cursor: Cursor {
        view: sheet.typed === "" ? sheet.mainItem : null
        onMoved: to => {
            const roll = body.item as Hale.Rolls;
            if (roll && to) {
                roll.show(to);
            }
        }
    }

    Item {
        anchors { fill: parent; leftMargin: sheet.left; rightMargin: sheet.right; topMargin: sheet.hangs ? sheet.gap : sheet.top; bottomMargin: sheet.hangs ? sheet.top : sheet.gap }

        Loader {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; bottom: sheet.listing ? rule.top : parent.bottom; bottomMargin: sheet.listing ? 12 : 0 }
            visible: sheet.typed === ""
            sourceComponent: ({ start: start, index: index, request: request, setup: setup })[sheet.pages.at]
        }

        Rectangle {
            id: rule
            visible: sheet.listing && sheet.typed === ""
            anchors { left: parent.left; right: parent.right; bottom: doors.top; bottomMargin: 14 }
            height: 1
            color: Hale.Look.hairline
        }
        Doors {
            id: doors
            visible: rule.visible
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            cursor: sheet.cursor
            inside: sheet.pages.at === "index"
            onTurned: sheet.pages.at = inside ? "start" : "index"
            onLeave: sheet.close()
        }

        Results {
            id: results
            anchors.fill: parent
            visible: sheet.typed !== ""
            library: sheet.library
            typed: sheet.typed
            most: sheet.roomy - 60 - sheet.top - sheet.gap
            pages: sheet.pages
            onOpened: sheet.close()
            onAsked: text => sheet.ask(text)
            onFollowed: {
                sheet.pages.at = "request";
                line.clear();
            }
            onSetUp: sheet.explain()
        }
    }

    Component {
        id: start
        Start {
            library: sheet.library
            cursor: sheet.cursor
            onOpened: sheet.close()
            onAsked: sheet.pages.at = "request"
            onSetUp: sheet.explain()
        }
    }
    Component {
        id: index
        Index {
            library: sheet.library
            cursor: sheet.cursor
            onOpened: sheet.close()
        }
    }
    Component {
        id: request
        Request {
            cursor: sheet.cursor
            pages: sheet.pages
            trouble: sheet.pages.trouble
            shut: sheet.pages.shut
            onAskAgain: text => sheet.ask(text)
            onOpenMemo: sheet.pages.openMemo()
        }
    }
    Component {
        id: setup
        SetUp {
            shut: sheet.pages.shut
        }
    }

    foot: Line {
        id: line
        anchors.fill: parent
        field: sheet
        onMoved: (dx, dy) => {
            if (sheet.typed !== "") {
                results.move(dy || dx);
            } else {
                sheet.cursor.move(dx, dy);
            }
        }
        onEntered: {
            if (sheet.typed !== "") {
                results.trigger();
            } else {
                sheet.cursor.trigger();
            }
        }
        onTouched: {
            // the keys count now, not what the pointer still rests on
            sheet.aimed = false;
            if (sheet.quiet) {
                pause.restart();
            }
        }
        onDecided: allow => Hale.Session.decide(String(Hale.Session.current.pending?.id ?? ""), allow)
        onSetUp: sheet.pages.openMemo()
    }
}
