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
    // The first one. `letter` is { text, screen, taken }; whoever takes it sets `taken`.
    signal typed(var letter)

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
        const letter = { text: text, screen: screen, taken: false };
        typed(letter);
        event.accepted = letter.taken;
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
