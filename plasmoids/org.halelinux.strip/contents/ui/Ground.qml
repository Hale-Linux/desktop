/*
    What the words of the strip stand on. Over the sky of Hale that is only a breath of paper and a
    hairline towards the desktop. A window pushed below the strip, a picture or a colour somebody chose
    as wallpaper, and a sky of the other time of day get the plain colour of the sky in front of them,
    because the words must stay readable. Who wants to see through it can: then the ground is only as
    dense as it has to be where words stand, and thinner between them.
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import org.halelinux.desktop as Hale
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

Item {
    id: ground

    required property ContainmentItem strip
    readonly property bool strange: waited && !Hale.Skies.clear(Screen.name, Hale.Look.day) || !Hale.Look.clear
    // The desktop may appear after the strip.
    property bool waited: false
    // the groups of widgets
    property list<Item> groups
    property bool loose: false
    readonly property bool covered: tasks.count > 0
    readonly property real thin: Hale.Look.strip.opacity

    readonly property bool dense: covered || strange || Hale.Look.strip.ground

    Rectangle {
        anchors.fill: parent
        color: ground.dense ? Hale.Look.faint(Hale.Look.sky, ground.thin) : Hale.Look.faint(Hale.Look.sheet, Hale.Look.day ? 0.5 : 0.6)
        radius: ground.loose ? Hale.Look.round : 0
        border { width: ground.loose ? 1 : 0; color: Hale.Look.hairline }
        Behavior on color {
            enabled: !Hale.Look.still
            ColorAnimation { duration: Hale.Look.quick }
        }
    }
    Rectangle {
        visible: !ground.loose
        width: parent.width
        height: 1
        y: Hale.Look.above ? parent.height - 1 : 0
        color: Hale.Look.hairline
    }
    Item {
        anchors.fill: parent
        clip: true
        visible: ground.dense && ground.thin < Hale.Look.density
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

    Timer {
        interval: 3000
        running: true
        onTriggered: ground.waited = true
    }
}
