/*
    What Enter would open, moved by the arrow keys. It is not the keyboard focus: that stays in
    the field, so one can go on typing at any moment.

    Everything that can be marked has `markable: true` and a signal `triggered`.
*/
import QtQuick
import org.halelinux.desktop as Hale

QtObject {
    id: cursor

    // the part of the sheet the keys move in
    property Item view: null
    property Item at: null
    // below the pointer
    property Item under: null
    // what the marked thing is, for names that do not say it
    readonly property string meaning: String((under ?? at)?.["meaning"] ?? "")
    signal moved(Item to)

    onViewChanged: {
        at = null;
        under = null;
    }

    function stops(): var {
        const found = [];
        const visit = item => {
            if (!item.visible || !item.enabled) {
                return;
            }
            if (item["markable"] === true) {
                found.push(item);
                return;
            }
            for (const child of item.children) {
                visit(child);
            }
        };
        if (view) {
            visit(view);
        }
        return found;
    }

    function box(item: Item): rect {
        return item.mapToItem(view, 0, 0, item.width, item.height);
    }

    function go(item: Item): void {
        // what was done last counts, also when the pointer still rests somewhere
        under = null;
        at = item;
        moved(item);
    }

    // From the field, which is below everything: up to the last row, down around to the first.
    function move(dx: int, dy: int): bool {
        // from the field down one comes to the first application, not to the button above it
        const items = stops().filter(item => at || dy <= 0 || item["later"] !== true);
        if (items.length === 0) {
            return false;
        }
        const boxes = items.map(box);
        const outside = Qt.rect(0, dy < 0 ? view.height + 1000 : -1000, 1, 1);
        let next = -1;
        if (at && at.visible) {
            next = Hale.Format.nearest(boxes, box(at), dx, dy);
        }
        if (next < 0 && dy !== 0) {
            next = Hale.Format.nearest(boxes, outside, 0, dy);
        }
        if (next < 0) {
            return false;
        }
        go(items[next]);
        return true;
    }

    // In reading order, for the Tab key.
    function step(by: int): bool {
        return at ? move(by, 0) || move(0, by) : move(0, by);
    }

    // What a right click on the marked thing offers.
    function showMenu(): bool {
        const can = at !== null && at.visible && typeof at["showMenu"] === "function";
        if (can) {
            at["showMenu"]();
        }
        return can;
    }

    function trigger(): bool {
        if (!at || !at.visible) {
            return false;
        }
        at["triggered"]();
        return true;
    }
}
