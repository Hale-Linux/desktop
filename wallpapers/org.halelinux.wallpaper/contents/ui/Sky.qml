/*
    The sky with the ring at rest, waiting or broken, and the arc that travels while Memo works.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: scene

    property bool day: false
    property string phase: "idle"

    readonly property real pixel: Screen.devicePixelRatio
    // The place of the ring: high enough to rise over the windows, its foot below the edge.
    readonly property real radius: Math.min(height * 0.5556, width * 0.46)
    readonly property point centre: Qt.point(width * 0.6146, height * 0.6481)
    readonly property bool failed: phase === "failed"
    property real opening: phase === "waiting" ? Hale.Look.ringGap * Math.PI / 180 : 0

    Behavior on opening {
        enabled: !Hale.Look.still && !Hale.Machine.slow
        NumberAnimation { duration: Hale.Look.slow; easing.type: Easing.OutCubic }
    }

    Image {
        id: veil
        visible: false
        source: Qt.resolvedUrl("../images/cloud.png")
    }

    ShaderEffect {
        id: drawn

        property real radius: scene.radius * scene.pixel
        property size size: Qt.size(width * scene.pixel, height * scene.pixel)
        property point centre: Qt.point(scene.centre.x * scene.pixel, scene.centre.y * scene.pixel)
        property size cover: {
            const wide = width / Math.max(1, height) * 9 / 16;
            return wide >= 1 ? Qt.size(1, 1 / wide) : Qt.size(wide, 1);
        }
        property real opening: scene.opening
        property real openAt: Hale.Look.ringOpenAt * Math.PI / 180
        property real broken: scene.failed ? 1 : 0
        property real cutAt: Hale.Look.ringCutAt * Math.PI / 180
        property point slip: Hale.Look.ringSlip
        // The line of the strip is the horizon: nothing of the halo crosses what stands there.
        property real foot: Hale.Look.above ? 1 : Hale.Look.stripHeight * scene.pixel
        // null at night while the sky is that of Hale: its colours are in the shader itself
        readonly property var stops: scene.day ? Hale.Look.daySky : Hale.Look.nightTint
        readonly property var night: Hale.Look.nightTint ?? ({})
        property real tinted: Hale.Look.nightTint ? 1 : 0
        property color mist: night.haze ?? "black"
        property color rim: night.crest ?? "black"
        property color edge: night.warmEdge ?? "black"
        property color cool: night.coolGlow ?? "black"
        property color above: stops?.top ?? "black"
        property color between: stops?.middle ?? "black"
        property color beneath: stops?.bottom ?? "black"
        property color glow: Hale.Look.daySky.light
        property color warm: Hale.Look.daySky.warm
        property color ink: Hale.Look.dayRing
        property Image cloud: veil

        anchors.fill: parent
        blending: false
        fragmentShader: Qt.resolvedUrl(scene.day ? "../shaders/day.frag.qsb" : "../shaders/night.frag.qsb")
        // Kept as a picture; the shader runs again only when something above changes.
        layer.enabled: true
        layer.smooth: false
    }

    Loader {
        anchors.fill: parent
        active: scene.phase === "working"
        sourceComponent: Arc {
            day: scene.day
            radius: drawn.radius
            centre: drawn.centre
            size: drawn.size
            pixel: scene.pixel
            foot: drawn.foot
            sky: drawn
        }
    }
}
