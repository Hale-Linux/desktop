/*
    Pinned and running applications beside the field. When there are many they move closer together.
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
    readonly property int size: Math.min(Hale.Look.lineMarks ? 26 : 28, Hale.Look.stripHeight - 16)
    readonly property real leastWidth: count > 0 ? count * size + (count - 1) * 8 : 0
    readonly property int gap: count < 2 ? 14 : Math.max(8, Math.min(14, Math.floor((most - count * size) / (count - 1))))

    height: size
    spacing: gap

    Repeater {
        id: repeater
        model: apps.tasks
        delegate: AppButton {
            tasks: apps.tasks
            size: apps.size
            reach: apps.gap / 2
        }
    }
}
