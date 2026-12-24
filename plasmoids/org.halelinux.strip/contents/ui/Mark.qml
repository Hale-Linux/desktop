/*
    The heavy part of the line below the widget the keyboard is on. Plasma marks it as well, but at
    the edge of the screen instead of on the line, so its mark gives way to this one.
*/
import QtQuick
import org.halelinux.desktop as Hale
import org.kde.kirigami as Kirigami

Rectangle {
    id: mark

    readonly property Item on: Window.active ? Window.activeFocusItem : null
    // It has no name to find it by, only what it draws.
    readonly property Item stock: {
        for (const view of Window.contentItem?.children ?? []) {
            for (const item of view.children) {
                if (item["imagePath"] === "widgets/tabbar") {
                    return item;
                }
            }
        }
        return null;
    }

    // the ring and its words without the applications, which are places of their own
    readonly property real reach: on ? on["marked"] ?? on.width : 0

    visible: reach > 0 && reach < parent.width / 2
    x: on ? on.Kirigami.ScenePosition.x - parent.Kirigami.ScenePosition.x - 7 : 0
    y: parent.height - Hale.Look.below - height
    width: reach + 14
    height: Hale.Look.heavy
    color: Hale.Look.accent

    Binding {
        target: mark.stock
        when: mark.stock !== null
        property: "visible"
        value: false
    }
}
