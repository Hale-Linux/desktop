/*
    What a right click on an application of the line offers.
*/
import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.taskmanager as TaskManager

PlasmaExtras.Menu {
    id: menu

    required property TaskManager.TasksModel tasks
    required property int row
    // null while the application goes away
    required property var task

    // The task can move or go while the menu is open.
    readonly property var place: tasks.makePersistentModelIndex(row)
    readonly property url launcher: task?.LauncherUrlWithoutIcon ?? ""
    readonly property bool windows: task?.IsWindow || task?.IsGroupParent || false
    readonly property bool kept: tasks.launcherPosition(launcher) !== -1

    placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup
    onStatusChanged: if (status === PlasmaExtras.Menu.Closed) {
        Qt.callLater(menu.destroy);
    }

    function open(): void {
        openRelative();
    }

    PlasmaExtras.MenuItem {
        text: Hale.Words.newWindow
        icon: "window-new"
        visible: menu.task?.CanLaunchNewInstance || false
        onClicked: menu.tasks.requestNewInstance(menu.place)
    }
    PlasmaExtras.MenuItem {
        text: menu.kept ? Hale.Words.drop : Hale.Words.keep
        icon: menu.kept ? "window-unpin" : "window-pin"
        visible: String(menu.launcher) !== ""
        onClicked: {
            if (menu.kept) {
                menu.tasks.requestRemoveLauncher(menu.launcher);
            } else {
                menu.tasks.requestAddLauncher(menu.launcher);
            }
        }
    }
    PlasmaExtras.MenuItem {
        separator: true
        visible: menu.windows
    }
    PlasmaExtras.MenuItem {
        text: Hale.Words.minimize
        icon: "window-minimize"
        visible: menu.windows && !menu.task?.IsGroupParent
        onClicked: menu.tasks.requestToggleMinimized(menu.place)
    }
    PlasmaExtras.MenuItem {
        text: menu.task?.IsGroupParent ? Hale.Words.closeAll : Hale.Words.close
        icon: "window-close"
        visible: menu.windows
        onClicked: menu.tasks.requestClose(menu.place)
    }
}
