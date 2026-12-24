/*
    Typing on the empty desktop, between the sky that sees the keys (Desk.qml) and the field on the
    same screen.

    The first letter opens the sheet, but the keyboard stays with the desktop, which passes on every
    key until there is a pause. A window that asks for the keyboard while somebody types loses
    letters: Qt drops the keys that arrive before it has noticed the change, and Plasma is busy
    in exactly that moment.
*/
pragma Singleton

import QtQuick

QtObject {
    // The first one. Whoever takes it sets `taken`; an answer inside the signal would be lost,
    // because Qt hands every listener a copy.
    signal typed(string text, string screen)
    property bool taken: false

    // Where the desktop on `screen` passes its keys on to, the next item getting what the one before
    // did not want.
    property string screen: ""
    property list<Item> to
    // The desktop does not have the keyboard any more: a click there, or another window.
    signal left

    // for a handler of key presses
    function offer(event: var, screen: string): void {
        const text = String(event.text);
        if (event.accepted || event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier) || text < " " || text === "\x7f") {
            return;
        }
        taken = false;
        typed(text, screen);
        event.accepted = taken;
    }

    function pass(screen: string, items: var): void {
        to = items;
        this.screen = screen;
    }
    function rest(): void {
        screen = "";
        to = [];
    }
}
