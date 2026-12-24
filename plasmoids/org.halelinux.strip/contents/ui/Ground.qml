/*
    What the words of the strip stand on. Over the sky of Hale that is only a breath of paper and a
    hairline towards the desktop. A window pushed below the strip, a picture or a colour somebody chose
    as wallpaper, and a sky of the other time of day get the plain colour of the sky in front of them,
    because the words must stay readable. Who wants to see through it can: then the ground is only as
    dense as it has to be where words stand, and thinner between them.
*/
pragma ComponentBehavior: Bound

import QtQuick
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
    // Thinner places between the words are worth it only where one sees through them. Otherwise they
    // would look like stains, and the whole strip is as dense as its words need.
    readonly property bool patchy: dense && thin < Hale.Look.density - 0.15

    readonly property real corner: loose ? Hale.Look.round : 0
    readonly property bool dense: covered || strange || Hale.Look.strip.ground

    Rectangle {
        anchors.fill: parent
        color: ground.dense ? Hale.Look.faint(Hale.Look.sky, ground.patchy ? ground.thin : Math.max(ground.thin, Hale.Look.density)) : Hale.Look.faint(Hale.Look.sheet, Hale.Look.day ? 0.5 : 0.6)
        radius: ground.corner
        Behavior on color {
            enabled: !Hale.Look.still
            ColorAnimation { duration: Hale.Look.quick }
        }
    }
    Repeater {
        model: ground.patchy ? ground.groups : []
        delegate: Rectangle {
            id: patch
            required property Item modelData
            // how far it takes to fade away; at an end of the strip it goes to the edge, with the same corners
            readonly property int fade: 72
            readonly property bool first: modelData.x < fade
            readonly property bool last: modelData.x + modelData.width > ground.width - fade
            readonly property color full: Hale.Look.faint(Hale.Look.sky, Math.min(1, (Hale.Look.density - ground.thin) / (1 - ground.thin) + 0.04))
            readonly property color none: Hale.Look.faint(Hale.Look.sky, 0)
            visible: modelData.width > 0
            x: first ? 0 : modelData.x - fade
            width: Math.max(1, (last ? ground.width : modelData.x + modelData.width + fade) - x)
            height: ground.height
            topLeftRadius: first ? ground.corner : 0
            bottomLeftRadius: topLeftRadius
            topRightRadius: last ? ground.corner : 0
            bottomRightRadius: topRightRadius
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: patch.first ? patch.full : patch.none }
                GradientStop { position: Math.min(0.5, (patch.fade - 6) / patch.width); color: patch.full }
                GradientStop { position: Math.max(0.5, 1 - (patch.fade - 6) / patch.width); color: patch.full }
                GradientStop { position: 1; color: patch.last ? patch.full : patch.none }
            }
        }
    }
    // above the patches, or it would fade at the ends
    Rectangle {
        visible: ground.loose
        anchors.fill: parent
        color: "transparent"
        radius: ground.corner
        border { width: 1; color: Hale.Look.hairline }
    }
    Rectangle {
        visible: !ground.loose
        width: parent.width
        height: 1
        y: Hale.Look.above ? parent.height - 1 : 0
        color: Hale.Look.hairline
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
