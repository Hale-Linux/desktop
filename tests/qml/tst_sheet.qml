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

        // what the paper covers, without the part that the strip draws
        function covered(sheet: var): rect {
            const at = sheet.mark.mapToItem(null, 0, 0);
            return Qt.rect(sheet.x + at.x, sheet.y + at.y, sheet.mark.width, sheet.mark.height);
        }

        function test_place_data(): var {
            return [
                { tag: "left", stand: Hale.Sheet.Stand.Left, covers: Qt.rect(100, 586, 520, 258) },
                { tag: "middle", stand: Hale.Sheet.Stand.Middle, covers: Qt.rect(640, 586, 520, 300) },
                { tag: "right", stand: Hale.Sheet.Stand.Right, covers: Qt.rect(1180, 586, 520, 258) }
            ];
        }
        function test_place(data: var): void {
            const sheet = createTemporaryObject(maker, this, { stand: data.stand });
            sheet.open();
            tryCompare(sheet, "rise", 1);
            compare(covered(sheet), data.covers);

            // Another popup gets a background: Plasma then finds its margins at this one as well.
            const popup = createTemporaryObject(other, this, { visible: true });
            popup.backgroundHints = PlasmaCore.Dialog.StandardBackground;
            verify(popup.margins.left > 0);
            sheet.paperHeight = 200;
            tryVerify(() => sheet.mark.height === data.covers.height - 100);
            const now = covered(sheet);
            compare(now.x, data.covers.x);
            compare(now.y, data.covers.y + 100);
            sheet.close();
            tryCompare(sheet, "visible", false);
            sheet.open();
            tryCompare(sheet, "rise", 1);
            compare(covered(sheet), now);
        }
    }
}
