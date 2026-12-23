/*
    What the words of the strip stand on. Over the sky of Hale that is nothing at all. A window
    pushed below the strip, or a picture somebody chose as wallpaper, gets the plain colour of the
    sky in front of it, because the words must stay readable.
*/
import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as DBus
import org.kde.taskmanager as TaskManager

Rectangle {
    id: ground

    required property ContainmentItem strip
    property bool foreign: false
    readonly property bool covered: tasks.count > 0

    color: Hale.Look.sky
    opacity: covered || foreign ? 0.94 : 0
    visible: opacity > 0

    Behavior on opacity {
        enabled: !Hale.Look.still
        NumberAnimation { duration: Hale.Look.quick }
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
        regionGeometry: Qt.rect(ground.strip.area.x, ground.strip.area.y + ground.strip.area.height - Hale.Look.stripHeight,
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
            ground.foreign = plugin !== "" && plugin !== "org.halelinux.wallpaper";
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
