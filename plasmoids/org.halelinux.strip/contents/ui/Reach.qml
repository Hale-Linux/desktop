/*
    Where the strip hears the pointer. Plasma computes that for a panel before the window has its new
    size, and again when the picture of its background changes. The strip has no such picture: when the
    screen grew after the login, everything beyond the old width was dead, although it was drawn.

    So the window is told once more after each change. It has no function for that, but computes the
    area again whenever its background is said to be another one.
*/
import QtQuick
import org.kde.plasma.core as PlasmaCore

Item {
    id: reach

    // the PanelView of Plasma, which has no type here
    readonly property var view: Window.window

    function tell(): void {
        const hints = view?.["backgroundHints"];
        if (hints !== undefined) {
            view["backgroundHints"] = hints === PlasmaCore.Types.NoBackground ? PlasmaCore.Types.StandardBackground : PlasmaCore.Types.NoBackground;
            view["backgroundHints"] = hints;
        }
    }

    onViewChanged: Qt.callLater(tell)
    Connections {
        target: reach.view
        function onWidthChanged(): void {
            Qt.callLater(reach.tell);
        }
        function onHeightChanged(): void {
            Qt.callLater(reach.tell);
        }
    }
}
