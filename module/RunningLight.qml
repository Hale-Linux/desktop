/*
    The light that runs along the lower edge of the field while Memo works.
*/
import QtQuick

Item {
    id: edge

    property bool runs: false
    readonly property bool moving: runs && visible && !Look.still && Window.visibility !== Window.Hidden
    property real at: 0.5

    height: Look.line
    clip: true
    visible: runs

    Rectangle {
        width: Math.min(120, edge.width / 3)
        height: parent.height
        x: edge.at * (edge.width + width) - width
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Look.faint(Look.accent, 0) }
            GradientStop { position: 0.5; color: Look.accent }
            GradientStop { position: 1; color: Look.faint(Look.accent, 0) }
        }
    }
    onMovingChanged: if (moving) {
        Machine.look();
    }
    // from the clock like the ring, so that all of them run together
    Timer {
        interval: Machine.slow ? 100 : 33
        repeat: true
        running: edge.moving
        triggeredOnStart: true
        onTriggered: edge.at = Date.now() % Look.turn / Look.turn
        onRunningChanged: if (!running) {
            edge.at = 0.5;
        }
    }
}
