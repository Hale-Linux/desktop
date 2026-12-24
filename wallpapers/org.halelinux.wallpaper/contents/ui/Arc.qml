/*
    The heavy part of the ring, travelling clockwise while Memo works. Only the pixels it covers
    are drawn. It stands still while nobody can see it, when the system asks for calm, and where
    drawing the whole desktop thirty times a second would take the processor from Memo's work.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: arc

    property bool day: false
    property alias radius: strip.radius
    property alias centre: strip.centre
    property alias size: strip.size
    property alias pixel: strip.pixel
    property alias foot: strip.foot
    property alias sky: strip.sky
    property alias ink: strip.ink

    // The small ring turns in 3.6 s. The great one is forty times as large and would race around
    // the screen, so it takes eight times as long.
    readonly property int turn: Hale.Look.turn * 8
    readonly property bool moving: !Hale.Look.still && !eye.covered && Hale.Machine.known && !Hale.Machine.slow && !tired
    // the card cannot keep up
    property bool tired: false

    Component.onCompleted: Hale.Machine.look()

    ShaderEffect {
        id: strip

        property real radius
        property point centre
        property size size
        property real pixel: 1
        property real foot
        property real head: Hale.Look.ringOpenAt * Math.PI / 180
        property real span: Hale.Look.ringArc * Math.PI / 180
        property real thick: arc.day ? 12 : 15
        property color ink: arc.day || !Hale.Look.nightTint ? Hale.Look.dayRing : Hale.Look.nightTint.crest
        property real tinted: Hale.Look.nightTint ? 1 : 0
        property ShaderEffect sky

        anchors.fill: parent
        blending: arc.day
        mesh: GridMesh { resolution: Qt.size(96, 1) }
        cullMode: ShaderEffect.NoCulling
        vertexShader: Qt.resolvedUrl("../shaders/arc.vert.qsb")
        fragmentShader: Qt.resolvedUrl(arc.day ? "../shaders/arc-day.frag.qsb" : "../shaders/arc-night.frag.qsb")
    }

    Eye {
        id: eye
    }

    // Steps instead of an animation: thirty a second look smooth at this speed.
    Timer {
        id: ticker

        property real last: 0
        property int late: 0

        interval: 33
        repeat: true
        running: arc.moving && arc.visible
        onRunningChanged: last = 0
        onTriggered: {
            const now = Date.now();
            if (last > 0) {
                late = now - last > 75 ? late + 1 : Math.max(0, late - 1);
                arc.tired = late > 12;
            }
            last = now;
            strip.head = (Hale.Look.ringOpenAt + now % arc.turn / arc.turn * 360) * Math.PI / 180;
        }
    }
}
