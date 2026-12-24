/*
    What nobody can take away by accident: the field with its ring, the way to talk to Memo, the
    stream, the status icons and the strip itself. They can be moved and look different, but edit mode
    does not offer to remove them. Should one be missing all the same, hale-field --mend puts it back.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Item {
    id: keep

    property var applets: []
    readonly property var kept: ["org.halelinux.field", "org.halelinux.panel", "org.halelinux.flow", "org.kde.plasma.systemtray"]
    // The first of each kind stays; a second one that somebody added can go again.
    readonly property var held: kept.map(plugin => applets.find(applet => applet.pluginName === plugin)).filter(applet => applet)

    component Hold: Item {
        id: hold
        required property var action
        // Plasma switches it on again whenever the desktop is locked or unlocked for changes
        function shut(): void {
            if (action && (action.enabled || action.visible)) {
                action.enabled = false;
                action.visible = false;
            }
        }
        onActionChanged: shut()
        Component.onCompleted: shut()
        Connections {
            target: hold.action
            function onChanged(): void {
                Qt.callLater(hold.shut);
            }
        }
    }

    Repeater {
        model: keep.held
        delegate: Hold {
            required property var modelData
            action: modelData.internalAction("remove")
        }
    }
    Hold {
        action: Plasmoid.internalAction("remove")
    }
}
