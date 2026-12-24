/*
    What the words of the strip stand on. Over the sky of Hale that is nothing at all. A window
    pushed below the strip, a picture or a colour somebody chose as wallpaper, and a sky of the other
    time of day get the plain colour of the sky in front of them, because the words must stay readable. Who wants to see through it can: then
    the ground is only as dense as it has to be where words stand, and thinner between them.
*/
import QtQuick
import QtQuick.Effects
import org.halelinux.desktop as Hale
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as DBus
import org.kde.taskmanager as TaskManager

Item {
    id: ground

    required property ContainmentItem strip
    property bool foreign: false
    // "night" or "day" when the sky does not follow the desktop
    property string fixed: ""
    readonly property bool strange: foreign || fixed !== "" && (fixed === "day") !== Hale.Look.day
    // the groups of widgets
    property list<Item> groups
    property bool loose: false
    readonly property bool covered: tasks.count > 0
    readonly property real thin: Hale.Look.strip.opacity

    opacity: covered || strange || Hale.Look.strip.ground ? 1 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !Hale.Look.still
        NumberAnimation { duration: Hale.Look.quick }
    }

    Rectangle {
        anchors.fill: parent
        color: Hale.Look.faint(Hale.Look.sky, ground.thin)
        radius: ground.loose ? Math.max(Hale.Look.radius, 5) : 0
        border { width: ground.loose ? 1 : 0; color: Hale.Look.hairline }
    }
    Item {
        anchors.fill: parent
        clip: true
        visible: ground.thin < Hale.Look.density
        Repeater {
            model: ground.groups
            delegate: RectangularShadow {
                required property Item modelData
                x: modelData.x - 14
                width: modelData.width + 28
                height: parent.height
                radius: 12
                blur: 24
                spread: 6
                color: Hale.Look.faint(Hale.Look.sky, Math.min(1, (Hale.Look.density - ground.thin) / (1 - ground.thin) + 0.04))
            }
        }
    }

    TaskManager.VirtualDesktopInfo {
        id: desktops
    }
    TaskManager.ActivityInfo {
        id: activities
    }
    TaskManager.TasksModel {
        id: tasks
        filterByVirtualDesktop: true
        filterByActivity: true
        filterMinimized: true
        filterHidden: true
        filterByRegion: TaskManager.RegionFilterMode.Intersect
        virtualDesktop: desktops.currentDesktop
        activity: activities.currentActivity
        regionGeometry: Qt.rect(ground.strip.area.x, Hale.Look.above ? ground.strip.area.y : ground.strip.area.y + ground.strip.area.height - Hale.Look.stripHeight,
            ground.strip.area.width, Hale.Look.stripHeight)
        groupMode: TaskManager.TasksModel.GroupDisabled
    }

    function readWallpaper(): void {
        if (Plasmoid.containment.screen < 0) {
            return;
        }
        DBus.SessionBus.asyncCall({
            service: "org.kde.plasmashell",
            path: "/PlasmaShell",
            iface: "org.kde.PlasmaShell",
            member: "wallpaper",
            signature: "(u)",
            arguments: [new DBus.uint32(Plasmoid.containment.screen)]
        }, reply => {
            const plugin = String(reply.value?.wallpaperPlugin ?? "");
            const kind = String(reply.value?.Kind ?? "sky");
            ground.foreign = plugin !== "" && (plugin !== "org.halelinux.wallpaper" || kind !== "sky");
            const mood = String(reply.value?.Mood ?? "auto");
            ground.fixed = mood === "night" || mood === "day" ? mood : "";
        }, () => {});
    }

    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "org.kde.plasmashell"
        path: "/PlasmaShell"
        iface: "org.kde.PlasmaShell"
        function dbuswallpaperChanged(screen: int): void {
            Qt.callLater(ground.readWallpaper);
        }
    }
    // The desktop may appear after the strip.
    Timer {
        interval: 1500
        running: true
        onTriggered: ground.readWallpaper()
    }
    Component.onCompleted: readWallpaper()
}
