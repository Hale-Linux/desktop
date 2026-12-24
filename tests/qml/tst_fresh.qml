import QtQuick
import QtTest
import org.halelinux.desktop as Hale

TestCase {
    id: test
    name: "Fresh"
    width: 100
    height: 100
    visible: true
    when: windowShown

    Hale.AppMark {
        id: mark
        application: "org.example.Something"
        icon: "folder"
        size: 22 // at this size an icon says each time that it was drawn
    }
    SignalSpy {
        id: drawn
        target: Hale.Fresh
        signalName: "icons"
    }
    SignalSpy {
        id: painted
        signalName: "paintedAreaChanged"
    }
    function image(at: Item): Item {
        for (const one of at.children) {
            const found = one.roundToIconSize !== undefined ? one : image(one);
            if (found) {
                return found;
            }
        }
        return null;
    }

    function init(): void {
        tryVerify(() => !Hale.Fresh.busy, 10000);
        Hale.Fresh.waits = [60, 150];
        painted.target = image(mark);
        wait(50);
        painted.clear();
        drawn.clear();
    }
    function cleanupTestCase(): void {
        Hale.Look.wishes = "";
    }

    // Quick changes one after the other are answered once they are over, twice, and then there is rest.
    function test_afterTheLast(): void {
        for (let i = 0; i < 5; i++) {
            Hale.Look.wishes = JSON.stringify({ version: 1, id: "a" + i });
            wait(20);
        }
        compare(drawn.count, 0);
        tryCompare(drawn, "count", 2);
        wait(400);
        compare(drawn.count, 2, "nothing goes on running");
    }
    function test_again(): void {
        Hale.Look.wishes = JSON.stringify({ version: 1, id: "b1" });
        tryCompare(drawn, "count", 1);
        Hale.Look.wishes = JSON.stringify({ version: 1, id: "b2" });
        tryCompare(drawn, "count", 3);
        wait(300);
        compare(drawn.count, 3);
        verify(painted.count >= 3, "the icon is drawn again each time: " + painted.count);
    }
}
