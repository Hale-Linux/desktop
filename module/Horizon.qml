/*
    The line everything stands on: bright below the ring, fading towards the far end.
*/
import QtQuick

Rectangle {
    id: horizon

    property color ink: Look.day ? Look.text : Look.ring

    height: Look.line
    color: "transparent"
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: Look.faint(horizon.ink, 0.92) }
        GradientStop { position: 0.34; color: Look.faint(horizon.ink, Look.day ? 0.42 : 0.30) }
        GradientStop { position: 1; color: Look.faint(horizon.ink, Look.day ? 0.24 : 0.13) }
    }
}
