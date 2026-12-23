/*
    The field. In the strip it is the ring with its word or the hint, and the applications on the
    same line. The Meta key or a click raises its sheet, see Field.qml.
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
    readonly property alias tasks: windows

    preferredRepresentation: fullRepresentation
    Plasmoid.icon: "search"

    function toggle(): void {
        if (!field) {
            field = sheet.createObject(root) as Field;
        }
        field.toggle();
    }

    Plasmoid.onActivated: toggle()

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
        }
    }

    fullRepresentation: Rest {
        tasks: windows
        room: root.room
        open: root.field?.wanted ?? false
        onActivated: root.toggle()
    }

    Component {
        id: sheet
        Field {
            applet: root
            tasks: windows
            area: Plasmoid.containment.screenGeometry
        }
    }
}
