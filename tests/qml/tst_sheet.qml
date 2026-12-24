import QtQuick
import QtTest
import org.halelinux.desktop as Hale
import org.kde.plasma.core as PlasmaCore

// Where the sheets stand on the screen.
Item {
    width: 400
    height: 300

    Component {
        id: maker
        Hale.Sheet {
            id: sheet
            property alias mark: mark
            area: Qt.rect(100, 0, 1600, 900)
            paperWidth: 520
            paperHeight: 300
            // the other popup of the test takes the focus
            hideOnWindowDeactivate: false
            Item {
                id: mark
                anchors.fill: parent
            }
        }
    }
    Component {
        id: other
        PlasmaCore.Dialog {
            location: PlasmaCore.Types.Floating
            backgroundHints: PlasmaCore.Dialog.NoBackground
            mainItem: Item { width: 100; height: 50 }
        }
    }

    TestCase {
        name: "Sheet"
        when: windowShown

        // what the paper covers
        function covered(sheet: var): rect {
            const at = sheet.mark.mapToItem(null, 0, 0);
            return Qt.rect(sheet.x + at.x, sheet.y + at.y, sheet.mark.width, sheet.mark.height);
        }
        // A window that opens is a pixel beside its place for a moment, several times, see Seat.qml.
        function sits(sheet: var, where: rect): void {
            tryVerify(() => {
                const now = covered(sheet);
                return ["x", "y", "width", "height"].every(side => now[side] === where[side]);
            }, 5000, "the paper never covers " + where);
        }

        // What was read only after the sheet opened lets the paper grow. A window that grew with it got
        // the size back that the compositor had confirmed last, and the paper was cut off.
        function test_growth(): void {
            const sheet = createTemporaryObject(maker, this, { stand: Hale.Sheet.Stand.Right, paperHeight: 220 });
            sheet.open();
            const size = Qt.size(sheet.width, sheet.height), at = Qt.point(sheet.x, sheet.y);
            sheet.paperHeight = 600;
            tryCompare(sheet, "rise", 1);
            tryCompare(sheet.mark, "height", 600);
            compare(Qt.size(sheet.width, sheet.height), size);
            tryVerify(() => sheet.x === at.x && sheet.y === at.y);
            // all of the paper is inside the window
            verify(sheet.mark.mapToItem(null, 0, 0).y >= 0);
            // and it never gets higher than the screen
            sheet.paperHeight = 5000;
            tryVerify(() => sheet.mark.height === Math.round(sheet.tallest));
            verify(sheet.mark.mapToItem(null, 0, 0).y >= 0);
        }

        function test_place_data(): var {
            return [
                { tag: "left", stand: Hale.Sheet.Stand.Left, covers: Qt.rect(108, 536, 520, 300) },
                { tag: "middle", stand: Hale.Sheet.Stand.Middle, covers: Qt.rect(640, 536, 520, 300) },
                { tag: "right", stand: Hale.Sheet.Stand.Right, covers: Qt.rect(1172, 536, 520, 300) }
            ];
        }
        function test_place(data: var): void {
            const sheet = createTemporaryObject(maker, this, { stand: data.stand });
            sheet.open();
            tryCompare(sheet, "rise", 1);
            sits(sheet, data.covers);

            // Another popup gets a background: Plasma then finds its margins at this one as well.
            const popup = createTemporaryObject(other, this, { visible: true });
            popup.backgroundHints = PlasmaCore.Dialog.StandardBackground;
            verify(popup.margins.left > 0);
            sheet.paperHeight = 200;
            const now = Qt.rect(data.covers.x, data.covers.y + 100, data.covers.width, 200);
            sits(sheet, now);
            sheet.close();
            tryCompare(sheet, "visible", false);
            sheet.open();
            tryCompare(sheet, "rise", 1);
            sits(sheet, now);
        }
    }
}
