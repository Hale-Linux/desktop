import QtQuick
import QtTest
import org.halelinux.desktop as Hale

Item {
    width: 800
    height: 600

    Hale.TextAction { id: action; text: "Durdur" }
    Hale.Block { id: block; y: 60; text: "İzin ver" }
    Hale.KeyCap { id: cap; y: 120; text: "Esc" }
    Hale.Markdown { id: answer; y: 160; width: 400; source: "**bir** iki" }
    Hale.Ring { id: ring; x: 500 }
    Hale.Rolls {
        id: rolls
        x: 500
        y: 100
        width: 200
        height: 100
        Column {
            Rectangle { id: first; width: 100; height: 80 }
            Rectangle { id: second; width: 100; height: 80 }
            Rectangle { id: third; width: 100; height: 80 }
        }
    }
    Hale.Rolls {
        id: small
        y: 300
        width: 200
        height: 100
        Rectangle { id: only; y: 10; width: 100; height: 40 }
    }

    SignalSpy { id: spy; signalName: "triggered" }

    TestCase {
        name: "Parts"
        when: windowShown

        function test_triggers_data() {
            return [{ tag: "words", item: action }, { tag: "block", item: block }];
        }
        function test_triggers(row) {
            spy.target = row.item;
            spy.clear();
            mouseClick(row.item);
            row.item.forceActiveFocus();
            verify(row.item.marked);
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_Space);
            compare(spy.count, 3);
        }

        function test_sizes() {
            verify(cap.implicitWidth >= cap.implicitHeight);
            verify(block.implicitWidth > 60);
            compare(ring.width, Hale.Look.ringSize);
        }

        function test_answer() {
            compare(answer.getText(0, answer.length), "bir iki");
            // a stream of pieces ends with everything on the screen
            for (let i = 0; i < 30; ++i) {
                answer.source += " " + i;
            }
            tryVerify(() => answer.getText(0, answer.length).endsWith(" 29"));
        }

        function test_rolls() {
            rolls.contentY = 0;
            rolls.show(third);
            compare(rolls.contentY, 140);
            rolls.show(second);
            compare(rolls.contentY, 80);
            rolls.show(first);
            compare(rolls.contentY, 0);
            small.show(only);
            compare(small.contentY, 0);
        }
    }
}
