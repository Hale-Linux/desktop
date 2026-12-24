/*
    The strip: time on the left, the field in the middle, status and the stream on the right.

    A containment of its own, because the stock panel lays its widgets out in a row while here the
    field stays in the exact middle of the screen and the corners stand at a fixed distance from
    the edges. There is no background: the strip stands on the sky.
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.halelinux.desktop as Hale
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

ContainmentItem {
    id: root

    readonly property int corner: Hale.Look.corner(width)
    // widgets by place; anything a person adds goes in front of the status icons
    property var places: ({ left: [], middle: [], right: [] })
    readonly property rect area: Containment.screenGeometry

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    Layout.fillWidth: true
    Layout.minimumWidth: 640
    Layout.preferredWidth: area.width
    Layout.preferredHeight: Hale.Look.stripHeight

    // Stock widgets take their colours from here, so status icons match the mood of the strip.
    Kirigami.Theme.inherit: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Window
    Kirigami.Theme.textColor: Hale.Look.text2
    Kirigami.Theme.disabledTextColor: Hale.Look.text3
    Kirigami.Theme.highlightColor: Hale.Look.accent
    Kirigami.Theme.backgroundColor: Hale.Look.sky
    Kirigami.Theme.negativeTextColor: Hale.Look.red
    Kirigami.Theme.positiveTextColor: Hale.Look.green

    function placeOf(plugin: string): string {
        return plugin === "org.halelinux.field" ? "middle" : plugin === "org.halelinux.clock" ? "left" : "right";
    }

    // The status icons and the word for the stream always close the row.
    function rank(plugin: string): int {
        return plugin === "org.halelinux.flow" ? 2 : plugin === "org.kde.plasma.systemtray" ? 1 : 0;
    }

    function arrange(): void {
        const order = String(Plasmoid.configuration.AppletOrder).split(";");
        const found = { left: [], middle: [], right: [] };
        for (const applet of Containment.applets) {
            found[placeOf(applet.pluginName)].push(applet);
        }
        for (const place in found) {
            found[place].sort((a, b) => rank(a.pluginName) - rank(b.pluginName)
                || order.indexOf(String(a.id)) - order.indexOf(String(b.id)) || a.id - b.id);
        }
        places = found;
    }

    Containment.onAppletAdded: Qt.callLater(root.arrange)
    Containment.onAppletRemoved: Qt.callLater(root.arrange)
    Component.onCompleted: arrange()

    Binding {
        target: Hale.Look
        property: "wish"
        value: Hale.Session.present ? Hale.Session.mood : ""
    }

    // Behind everything: what the sheets in the corners continue into, and a plain ground when a
    // window or a foreign wallpaper would make the words unreadable.
    Ground {
        anchors.fill: parent
        strip: root
    }
    Papers {
        id: papers
        anchors.fill: parent
        widgets: root.places.left.concat(root.places.right)
        strip: root
    }

    // On a narrow screen the sheet of the field reaches over the corners. What would stand half
    // under its edge steps back until it is closed.
    readonly property var middleWidget: root.places.middle.length > 0 ? itemFor(root.places.middle[0]) : null
    readonly property var field: middleWidget?.sheet ?? null
    readonly property real beside: (width - (field && field.rise > 0 ? field.paperWidth : 0)) / 2

    Corner {
        id: leftCorner
        anchors { left: parent.left; leftMargin: root.corner; top: parent.top }
        visible: x + width + 12 < root.beside
        strip: root
        widgets: root.places.left
    }
    Corner {
        id: rightCorner
        anchors { right: parent.right; rightMargin: root.corner; top: parent.top }
        visible: root.width - x + 12 < root.beside
        strip: root
        widgets: root.places.right
    }
    Item {
        // The sheets of the corners lie over the ends of the field.
        id: free
        x: papers.coveredLeft
        width: root.width - x - papers.coveredRight
        height: root.height
        clip: papers.coveredLeft + papers.coveredRight > 0

        Corner {
            // in the middle of the screen, whatever stands in the corners
            id: middle
            readonly property real room: root.width - 2 * (root.corner + 24 + Math.max(leftCorner.width, rightCorner.width))
            x: Math.round((root.width - width) / 2) - free.x
            anchors.top: parent.top
            strip: root
            widgets: root.places.middle
            limit: room
        }
    }

    TrayKeeper {
        strip: root
        applets: root.places.right
    }

    PlasmaCore.Action {
        id: configure
        text: Hale.Words.settings
        icon.name: "configure"
    }
}
