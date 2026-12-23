/*
    Whether a maximized or full screen window hides the wallpaper of this screen.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.kde.taskmanager as TaskManager

Item {
    id: eye

    property int hiding: 0
    readonly property bool covered: hiding > 0

    TaskManager.ActivityInfo {
        id: activities
    }
    TaskManager.TasksModel {
        id: windows
        screenGeometry: Qt.rect(eye.Screen.virtualX, eye.Screen.virtualY, eye.Screen.width, eye.Screen.height)
        activity: activities.currentActivity
        filterByScreen: true
        filterByActivity: true
        filterByCurrentVirtualDesktop: true
        filterMinimized: true
        filterHidden: true
        groupMode: TaskManager.TasksModel.GroupDisabled
    }
    Instantiator {
        model: windows
        delegate: QtObject {
            required property var model
            readonly property bool covers: (model.IsMaximized || model.IsFullScreen) ?? false
            property bool counted: false
            onCoversChanged: count(covers)
            Component.onCompleted: count(covers)
            Component.onDestruction: count(false)

            function count(now: bool): void {
                if (now !== counted) {
                    counted = now;
                    eye.hiding += now ? 1 : -1;
                }
            }
        }
    }
}
