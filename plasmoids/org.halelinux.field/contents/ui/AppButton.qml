/*
    One application on the line: dim while it is only pinned, bright while it runs, with the heavy
    part of the line below it while it has the focus.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.core as PlasmaCore
import org.kde.taskmanager as TaskManager

Item {
    id: button

    required property int index
    required property var model
    required property TaskManager.TasksModel tasks
    // half of the gap to the neighbour also belongs to the button
    property real reach: 15

    readonly property bool running: model.IsWindow || model.IsStartup || model.IsGroupParent || false
    readonly property bool active: model.IsActive || false
    readonly property bool calling: model.IsDemandingAttention || false
    readonly property string title: model.AppName || model.display || ""

    width: 24
    height: 24

    Accessible.role: Accessible.Button
    Accessible.name: running ? title + ", " + Hale.Words.running : title
    Accessible.onPressAction: button.press()
    activeFocusOnTab: true
    Keys.onReturnPressed: button.press()
    Keys.onSpacePressed: button.press()
    Keys.onMenuPressed: button.showMenu()

    // The window comes forward; pressed again it goes away, or the next one of the same
    // application takes its place.
    function press(): void {
        const own = tasks.makeModelIndex(index);
        if (model.IsGroupParent) {
            tasks.requestActivate(nextWindow());
        } else if (model.IsWindow && active) {
            tasks.requestToggleMinimized(own);
        } else {
            tasks.requestActivate(own);
        }
    }

    function nextWindow(): var {
        const count = model.ChildCount;
        const child = row => tasks.makeModelIndex(index, row);
        const read = (row, role) => tasks.data(child(row), role);
        let latest = 0;
        for (let row = 0; row < count; ++row) {
            if (read(row, TaskManager.AbstractTasksModel.IsActive)) {
                return child((row + 1) % count);
            }
            if (read(row, TaskManager.AbstractTasksModel.LastActivated) > read(latest, TaskManager.AbstractTasksModel.LastActivated)) {
                latest = row;
            }
        }
        return child(latest);
    }

    function showMenu(): void {
        const menu = menuFactory.createObject(button) as AppMenu;
        menu.open();
    }

    // The window manager lets a minimized window fly to its mark on the line.
    function publish(): void {
        if (running) {
            tasks.requestPublishDelegateGeometry(tasks.makeModelIndex(index), Qt.rect(x, y, width, height), button);
        }
    }
    Timer {
        id: publishing
        interval: 400
        onTriggered: button.publish()
    }
    onRunningChanged: publishing.restart()
    onXChanged: publishing.restart()
    onIndexChanged: publishing.restart()
    Component.onCompleted: publishing.restart()

    Component {
        id: menuFactory
        AppMenu {
            visualParent: button
            tasks: button.tasks
            row: button.index
            task: button.model
        }
    }

    Hale.AppMark {
        id: mark
        application: button.model.LauncherUrlWithoutIcon ? String(button.model.LauncherUrlWithoutIcon) : button.model.AppId ?? ""
        icon: button.model.decoration
        color: button.active || area.containsMouse ? Hale.Look.text : button.running ? Hale.Look.text2 : Hale.Look.text3
        lively: area.containsMouse
        opacity: button.running || area.containsMouse || drawing !== "" ? 1 : 0.72
    }

    Rectangle {
        visible: button.active || button.calling || button.activeFocus
        anchors { left: parent.left; right: parent.right; margins: -7 }
        y: button.height + 9 - height
        height: button.active || button.activeFocus ? Hale.Look.heavy : Hale.Look.line
        color: Hale.Look.accent
    }

    PlasmaCore.ToolTipArea {
        anchors { fill: parent; leftMargin: -button.reach; rightMargin: -button.reach; topMargin: -12; bottomMargin: -9 }
        mainText: button.title
        subText: button.running && button.model.display !== button.title ? button.model.display : ""
        location: PlasmaCore.Types.BottomEdge

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton) {
                    button.tasks.requestNewInstance(button.tasks.makeModelIndex(button.index));
                } else if (mouse.button === Qt.LeftButton) {
                    button.press();
                }
            }
            onPressed: mouse => {
                if (mouse.button === Qt.RightButton) {
                    button.showMenu();
                }
            }
        }
    }
}
