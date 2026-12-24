/*
    A row of widgets, each as wide as it wants to be, all with their middle on one line.
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.halelinux.desktop as Hale
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

Row {
    id: corner

    required property ContainmentItem strip
    property var widgets: []
    // the most a widget may take, 0 for no limit
    property real limit: 0

    height: parent.height
    spacing: 4

    Repeater {
        model: corner.widgets
        delegate: Item {
            id: place

            required property var modelData
            readonly property var widget: corner.strip.itemFor(modelData)
            readonly property bool own: modelData.pluginName.startsWith("org.halelinux.")
            // never 0: Plasma does not create what a widget shows before it has some size
            readonly property real wanted: !widget ? 1
                : Math.max(widget.Layout.preferredWidth, widget.Layout.minimumWidth, own ? 1 : 24)

            // Some widgets of others want a width that follows from the one they have. They get it a
            // moment later, so that this comes to rest instead of going round.
            property real settled: 1
            function settle(): void {
                settled = wanted;
            }
            onWantedChanged: if (!own) {
                Qt.callLater(settle);
            }
            readonly property real share: own ? wanted : settled

            // Status icons and widgets of others get a height that keeps them in one row.
            width: Math.round(corner.limit > 0 ? Math.min(share, corner.limit) : share)
            height: own ? corner.height : 32
            y: Math.round((corner.height - height) / 2)
            visible: modelData.status !== PlasmaCore.Types.HiddenStatus

            Component.onCompleted: {
                attach();
                settle();
            }
            // Asking for a widget can create it, in the middle of finding out how wide this is.
            onWidgetChanged: Qt.callLater(attach)

            function attach(): void {
                if (widget) {
                    widget.parent = place;
                    widget.anchors.fill = place;
                    widget.visible = true;
                }
            }

            Binding {
                target: place.widget
                when: place.widget?.hasOwnProperty("bar") ?? false
                property: "bar"
                value: corner.strip.bar
            }
            Binding {
                target: place.widget
                when: place.widget?.hasOwnProperty("room") ?? false
                property: "room"
                value: corner.limit
            }
        }
    }
}
