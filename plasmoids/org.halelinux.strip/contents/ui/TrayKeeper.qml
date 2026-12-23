/*
    Keeps the corner quiet: the icon of a program that is new to the tray goes behind the arrow.
    That happens once per program. Whoever wants one in sight sets it to shown in the settings of
    the tray, and it stays there.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid

Item {
    id: keeper

    required property ContainmentItem strip
    property var applets: []
    readonly property var tray: applets.find(applet => applet.pluginName === "org.kde.plasma.systemtray") ?? null

    function meet(item: string): void {
        const seen = Array.from(Plasmoid.configuration.traySeen);
        if (!tray || item === "" || seen.includes(item)) {
            return;
        }
        Plasmoid.configuration.traySeen = seen.concat(item);
        const hidden = Array.from(tray.configuration.hiddenItems);
        if (!hidden.includes(item) && !Array.from(tray.configuration.shownItems).includes(item)) {
            tray.configuration.hiddenItems = hidden.concat(item);
        }
    }

    Instantiator {
        model: keeper.tray?.systemTrayModel ?? null
        delegate: QtObject {
            required property var model
            Component.onCompleted: if (model.itemType === "StatusNotifier") {
                keeper.meet(String(model.itemId ?? ""));
            }
        }
    }
}
