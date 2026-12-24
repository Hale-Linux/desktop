import QtQuick
import QtTest
import org.halelinux.desktop as Hale

// Like the desktop: a view that wants some keys, and beside it the sky with its Desk. The line of
// the field is in another window.
Item {
    id: root
    width: 200
    height: 200

    property string others: ""
    property bool away: false
    property bool passes: true

    Item {
        id: view
        focus: true
        Keys.onPressed: event => event.accepted = [Qt.Key_Left, Qt.Key_Return].includes(event.key)
    }
    Hale.Desk {
        id: desk
        place: "A"
    }

    Window {
        id: sheet
        TextInput {
            id: line
            property int entered: 0
            Keys.onReturnPressed: ++entered
        }
        Item {
            id: board
            Keys.onPressed: event => {
                root.others += event.key === Qt.Key_Escape ? "E" : "?";
                event.accepted = true;
            }
        }
    }

    // on another screen
    Connections {
        target: Hale.Typing
        function onTyped(text: string, screen: string): void {
            if (!Hale.Typing.taken && screen === "B") {
                Hale.Typing.taken = true;
                root.others += "B";
            }
        }
    }
    Connections {
        target: Hale.Typing
        function onTyped(text: string, screen: string): void {
            if (!root.away && !Hale.Typing.taken && screen === "A") {
                Hale.Typing.taken = true;
                line.text += text;
                if (root.passes) {
                    Hale.Typing.pass("A", [line, board]);
                }
            }
        }
    }
    SignalSpy {
        id: left
        target: Hale.Typing
        signalName: "left"
    }

    TestCase {
        name: "Typing"
        when: windowShown

        function init(): void {
            Hale.Typing.rest();
            line.clear();
            line.entered = 0;
            root.others = "";
            root.away = false;
            root.passes = true;
            view.forceActiveFocus();
            left.clear();
        }

        function test_passesAllKeys(): void {
            for (const key of "dol fino") {
                keyClick(key);
            }
            keyClick(Qt.Key_Backspace);
            keyClick(Qt.Key_Left);
            keyClick("x");
            compare(line.text, "dol fixn");
            keyClick(Qt.Key_Return);
            compare(line.entered, 1);
            keyClick(Qt.Key_Escape);
            compare(root.others, "E");
            compare(left.count, 0);
        }

        // The sheet has taken the keyboard: the view is where it was.
        function test_givesTheFocusBack(): void {
            keyClick("a");
            verify(desk.activeFocus);
            Hale.Typing.rest();
            verify(view.activeFocus);
            compare(left.count, 0);
        }

        function test_clickOnTheDesktop(): void {
            keyClick("a");
            view.forceActiveFocus();
            compare(left.count, 1);
            Hale.Typing.rest();
            verify(view.activeFocus);
        }

        function test_notLetters(): void {
            for (const key of [Qt.Key_Left, Qt.Key_Return, Qt.Key_Backspace, Qt.Key_Delete, Qt.Key_Escape]) {
                keyClick(key);
            }
            keyClick("c", Qt.ControlModifier);
            keyClick("x", Qt.AltModifier);
            compare(line.text, "");
            root.passes = false;
            keyClick("d", Qt.ShiftModifier);
            compare(line.text.toLowerCase(), "d");
            compare(root.others, "");
        }

        // Without a field on this screen Plasma goes its own way.
        function test_nobody(): void {
            root.away = true;
            const event = { text: "a", modifiers: 0, accepted: false };
            Hale.Typing.offer(event, "A");
            verify(!event.accepted);
            Hale.Typing.offer(event, "B");
            verify(event.accepted);
            compare(root.others, "B");
        }
    }
}
