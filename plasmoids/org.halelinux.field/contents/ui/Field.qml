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

    // start, index, request or setup; the results lie over it while something is typed
    property string page: "start"
    property string trouble: ""
    // Memo finished while nobody was looking
    property bool unseen: false
    readonly property string typed: line.text.trim()
    readonly property string shown: typed !== "" ? "results" : page
    // a question that is answered here and not on the screen of the system
    readonly property bool here: shown === "request" && ((body.item as Request)?.here ?? false)
    readonly property string spoken: !wanted ? "" : typed !== "" ? results.spoken
        : cursor.at ? cursor.at.Accessible.name : (body.item as Request)?.spoken ?? ""
    readonly property bool listing: ["start", "index", "results"].includes(shown)

    // where things stand in the paper
    readonly property int left: 88
    readonly property int right: 36
    readonly property int top: listing ? 26 : 36
    // from the last thing on the paper down to the line
    readonly property int gap: 74

    paperWidth: Math.min(Math.max(840, rest.width + 38 + 36), area.width - 48)
    paperHeight: shown === "index" ? 640 : listing ? 480 : Math.max(240, top + (body.item?.implicitHeight ?? 0) + gap)
    reach: tallest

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

    function begin(text: string): void {
        if (Hale.Session.busy) {
            page = "request";
            line.clear();
            return;
        }
        trouble = "";
        page = "request";
        line.clear();
        Hale.Session.ask(text, reason => {
            if (reason === "Busy") {
                Hale.Session.refresh();
                return;
            }
            // Session forgot the question, so it is put back to be tried again.
            Hale.Session.current = { id: "", ask: text, state: "failed", answer: "", steps: [] };
            sheet.trouble = Hale.Words.notPassed;
        });
    }

    onOpened: {
        brought = "";
        line.clear();
        line.measure();
        page = Hale.Session.busy || unseen ? "request" : "start";
        unseen = false;
        trouble = "";
        Hale.Session.look();
        library.look();
        line.take();
    }
    onClosed: {
        line.clear();
        cursor.at = null;
        page = "start";
        Hale.Session.lookAway();
    }
    // The service does not know the request any more.
    readonly property bool blank: page === "request" && Hale.Session.known && !Hale.Session.current.ask
    onBlankChanged: if (blank) {
        page = "start";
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

    Connections {
        target: Hale.Session
        function onPhaseChanged(): void {
            if (!sheet.wanted && !Hale.Session.busy && ["idle", "failed"].includes(Hale.Session.phase) && sheet.worked) {
                sheet.unseen = true;
            }
            sheet.worked = Hale.Session.busy;
        }
    }
    property bool worked: Hale.Session.busy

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
        id: pages
        anchors { fill: parent; leftMargin: sheet.left; rightMargin: sheet.right; topMargin: sheet.top; bottomMargin: sheet.gap }

        Loader {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; bottom: sheet.listing ? rule.top : parent.bottom; bottomMargin: sheet.listing ? 12 : 0 }
            visible: sheet.typed === ""
            sourceComponent: ({ start: start, index: index, request: request, setup: setup })[sheet.page]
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
            inside: sheet.page === "index"
            onTurned: sheet.page = inside ? "start" : "index"
            onLeave: sheet.close()
        }

        Results {
            id: results
            anchors.fill: parent
            visible: sheet.typed !== ""
            library: sheet.library
            typed: sheet.typed
            onOpened: sheet.close()
            onAsked: text => sheet.begin(text)
            onFollowed: {
                sheet.page = "request";
                line.clear();
            }
            onSetUp: {
                sheet.page = "setup";
                line.clear();
            }
        }
    }

    Component {
        id: start
        Start {
            library: sheet.library
            cursor: sheet.cursor
            onOpened: sheet.close()
            onAsked: sheet.page = "request"
            onSetUp: sheet.page = "setup"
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
            trouble: sheet.trouble
            onAskAgain: text => sheet.begin(text)
            onLeave: sheet.close()
        }
    }
    Component {
        id: setup
        SetUp {}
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
        onTouched: if (sheet.quiet) {
            pause.restart();
        }
        onDecided: allow => Hale.Session.decide(String(Hale.Session.current.pending?.id ?? ""), allow)
        onSetUp: {
            sheet.close();
            Hale.Session.openAssistant(() => {});
        }
    }
}
