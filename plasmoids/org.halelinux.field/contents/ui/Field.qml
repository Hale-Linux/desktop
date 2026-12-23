import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager

Hale.Sheet {
    required property PlasmoidItem applet
    required property TaskManager.TasksModel tasks
    paperWidth: 840
    paperHeight: 560
}
