/*
    The ring: thin and closed at rest, partly heavy and turning while Memo works, open while it
    waits for the person, broken when something failed. Always shown together with its word.
*/
import QtQuick
import QtQuick.Shapes
import "RingPath.js" as RingPath
import "Tokens.js" as Tokens

Item {
    id: ring

    // idle, working, waiting, failed or off
    property string phase: "idle"
    property real size: Look.ringSize
    property real stroke: Tokens.ring.smallStroke
    property color color: Look.ring
    // false keeps the heavy part where it is, for example in a list of finished things
    property bool moving: true

    readonly property bool turning: phase === "working" && moving && visible && !Look.still
        && Window.visibility !== Window.Hidden
    property real gap: phase === "waiting" ? Tokens.ring.openGap : 0

    implicitWidth: size
    implicitHeight: size

    Behavior on gap {
        enabled: !Look.still
        NumberAnimation { duration: Look.normal; easing.type: Easing.OutCubic }
    }

    Shape {
        width: ring.size
        height: ring.size
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: ring.color
            strokeWidth: ring.stroke
            fillColor: "transparent"
            capStyle: ring.phase === "failed" ? ShapePath.FlatCap : ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: RingPath.outline(ring.phase, ring.size, ring.stroke, ring.gap) }
        }
    }

    Shape {
        id: weight
        width: ring.size
        height: ring.size
        visible: ring.phase === "working"
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: ring.color
            PathSvg { path: RingPath.heavy(ring.size, ring.stroke) }
        }
    }

    onTurningChanged: if (turning) {
        Machine.look();
    }

    // Thirty steps a second are smooth at this size and cost half of a full animation. The angle
    // comes from the clock, so all rings on the screen turn together.
    Timer {
        interval: Machine.slow ? 100 : 33
        repeat: true
        running: ring.turning
        triggeredOnStart: true
        onTriggered: weight.rotation = Date.now() % Look.turn / Look.turn * 360
        onRunningChanged: if (!running) {
            weight.rotation = 0;
        }
    }
}
