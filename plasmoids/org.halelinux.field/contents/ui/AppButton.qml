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
    property AppMenu menu: null

    readonly property int size: Hale.Look.lineMarks ? 24 : 28
    width: size
    height: size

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
        if (menu === null) {
            menu = menuFactory.createObject(button) as AppMenu;
            menu.open();
        }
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
        size: button.size
        application: button.model.LauncherUrlWithoutIcon ? String(button.model.LauncherUrlWithoutIcon) : button.model.AppId ?? ""
        icon: button.model.decoration
        color: button.active || area.containsMouse ? Hale.Look.text : button.running ? Hale.Look.text2 : Hale.Look.text3
        lively: area.containsMouse
        opacity: button.running || area.containsMouse || !lines || drawing !== "" ? 1 : 0.72
    }

    Rectangle {
        visible: button.active || button.calling
        anchors { left: parent.left; right: parent.right; margins: -7 }
        y: Hale.Look.above ? button.size / 2 - 21 : button.height + 21 - button.size / 2 - height
        height: button.active ? Hale.Look.heavy : Hale.Look.line
        color: Hale.Look.accent
    }

    PlasmaCore.ToolTipArea {
        anchors { fill: parent; leftMargin: -button.reach; rightMargin: -button.reach; topMargin: Hale.Look.above ? button.size / 2 - 21 : -12; bottomMargin: Hale.Look.above ? -12 : -9 }
        mainText: button.title
        subText: button.running && button.model.display !== button.title ? button.model.display : ""
        // the title of a window can be anything
        textFormat: Text.PlainText
        location: Hale.Look.above ? PlasmaCore.Types.TopEdge : PlasmaCore.Types.BottomEdge
        active: button.visible
        // A menu takes the pointer away while the button is down. Nobody tells the area below that
        // it went up again, and it would neither notice the next click nor the leaving. Switching
        // off what is around it lets go of the pointer, once the press is through.
        enabled: button.menu === null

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
                    Qt.callLater(button.showMenu);
                }
            }
            // with a finger or a pen
            onPressAndHold: Qt.callLater(button.showMenu)
        }
    }
}
