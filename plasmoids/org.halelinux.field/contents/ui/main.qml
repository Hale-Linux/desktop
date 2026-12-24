/*
    The field. In the strip it is a place with the ring and its word or the hint, and the
    applications beside it. The Meta key or a click raises its sheet, see Field.qml.
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.halelinux.desktop as Hale
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root

    // how much the strip can give at most, 0 when it does not say
    property real room: 0
    property Field field: null
    // the strip on the screen, from the strip
    property rect bar
    // for the strip
    readonly property Field sheet: field
    readonly property alias tasks: windows

    preferredRepresentation: fullRepresentation
    Plasmoid.icon: "search"

    function prepare(): void {
        if (!field && fullRepresentationItem) {
            field = paper.createObject(root) as Field;
        }
    }

    function toggle(): void {
        prepare();
        field?.toggle();
    }

    // Built once the desktop is quiet, so that the first press of the key is as fast as the next.
    Timer {
        interval: 4000
        running: true
        onTriggered: root.prepare()
    }

    Typed {
        id: desktop
        open: root.field?.wanted ?? false
        onLetter: text => {
            root.prepare();
            root.field?.openQuietly();
            root.field?.append(text);
        }
        onWhole: text => {
            root.prepare();
            root.field?.openQuietly();
            root.field?.bring(text);
        }
    }
    Plasmoid.onActivated: if (!desktop.claim()) {
        toggle();
    }

    TaskManager.ActivityInfo {
        id: activities
    }

    TaskManager.TasksModel {
        id: windows

        activity: activities.currentActivity
        filterByActivity: true
        filterByCurrentVirtualDesktop: true
        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        groupingWindowTasksThreshold: -1
        sortMode: TaskManager.TasksModel.SortManual
        launchInPlace: true
        separateLaunchers: true
        hideActivatedLaunchers: true

        property bool restored: false
        onLauncherListChanged: if (restored) {
            Plasmoid.configuration.launchers = launcherList;
        }
        Component.onCompleted: {
            launcherList = Plasmoid.configuration.launchers;
            restored = true;
            root.dress();
        }
    }

    // A design may bring its own apps for the line. Nothing happens while the service is away.
    readonly property string design: Hale.Session.present ? Hale.Session.design : "?"
    onDesignChanged: Qt.callLater(root.dress)
    function dress(): void {
        if (design === "?" || !windows.restored) {
            return;
        }
        const config = Plasmoid.configuration;
        const step = Hale.Design.appsStep(Hale.Design.read(design).strip.apps, Array.from(windows.launcherList),
            String(config.launchersOfDesign ?? ""), Array.from(config.launchersBefore ?? []));
        if (step) {
            config.launchersOfDesign = step.applied;
            config.launchersBefore = step.own;
            windows.launcherList = step.now;
        }
    }

    fullRepresentation: Rest {
        tasks: windows
        room: root.room
        // The sheet draws the same while it is on the screen.
        opacity: (root.field?.rise ?? 0) > 0 ? 0 : 1
        // It may open with a text, and before it rises both lie on each other.
        wordless: (root.field?.wanted ?? false) && root.field?.typed !== ""
        onActivated: {
            root.prepare();
            if (root.field && !root.field.wanted) {
                root.field.pages.sought = true;
            }
            root.toggle();
        }
    }

    Component {
        id: paper
        Field {
            applet: root
            tasks: windows
            rest: root.fullRepresentationItem as Rest
            area: Plasmoid.containment.screenGeometry
            bar: root.bar
        }
    }
}
