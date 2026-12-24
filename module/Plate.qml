/*
    The ground of everything that can be pressed or chosen. The same form everywhere: nothing at rest,
    a tint below the pointer or for what is chosen, a frame for what has the keyboard.
*/
import QtQuick

Rectangle {
    // below the pointer
    property bool warm: false
    // chosen, or open
    property bool on: false
    property bool focused: false
    // seen also at rest
    property bool solid: false

    radius: Math.min(Look.soft, height / 2)
    color: on ? Look.selection : warm ? Look.faint(Look.text, 0.1) : solid ? Look.faint(Look.text, 0.06) : "transparent"
    border { width: focused ? 2 : 0; color: Look.accent }
}
