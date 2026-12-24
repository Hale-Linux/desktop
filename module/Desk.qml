/*
    The keys of the empty desktop. A letter that no icon there wants goes to the field on this screen;
    while its sheet waits for the keyboard, all keys do, see Typing.qml.
*/
import QtQuick

Item {
    id: desk

    // the name of the screen
    property string place: Screen.name
    readonly property bool passing: Typing.screen !== "" && Typing.screen === place
    property Item before: null

    Keys.forwardTo: passing ? Typing.to : []
    onPassingChanged: {
        if (passing) {
            before = Window.activeFocusItem;
            forceActiveFocus();
        } else {
            if (focus) {
                before?.forceActiveFocus();
            }
            before = null;
        }
    }
    onActiveFocusChanged: if (!activeFocus && passing) {
        Typing.left();
    }

    // Keys end at the bottom of the window when nobody wants them.
    Connections {
        target: desk.Window.window?.contentItem?.Keys ?? null
        function onPressed(event: var): void {
            if (!desk.passing) {
                Typing.offer(event, desk.place);
            }
        }
    }
}
