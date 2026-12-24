/*
    Pinned and running applications on the line. When there are many they move closer together.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale
import org.kde.taskmanager as TaskManager

Row {
    id: apps

    required property TaskManager.TasksModel tasks
    // room for all of them, and the least they need
    property real most: 600
    readonly property int count: repeater.count
    readonly property int size: Hale.Look.lineMarks ? 24 : 28
    readonly property real leastWidth: count > 0 ? count * size + (count - 1) * 12 : 0
    readonly property int gap: count < 2 ? 30 : Math.max(12, Math.min(30, Math.floor((most * 0.5 - count * size) / (count - 1))))

    height: size
    spacing: gap

    Repeater {
        id: repeater
        model: apps.tasks
        delegate: AppButton {
            tasks: apps.tasks
            reach: Math.min(15, apps.gap / 2)
        }
    }
}
