/*
    The great ring over a picture or a colour. At rest there is none, because the picture is what was
    wanted; it comes when Memo works, waits for the person or could not do something.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: halo

    property bool day: false
    property string phase: "idle"
    property color ink: Hale.Look.ring

    readonly property bool telling: tells(phase)
    function tells(what: string): bool {
        return ["working", "waiting", "failed"].includes(what);
    }
    // the same place as in the sky, so that it lies on the ring of the pictures of Hale
    readonly property real radius: Math.min(height * 0.5556, width * 0.46)
    // What it said last, while it fades. `telling` is still the old one when the phase changes.
    property string said: "working"
    onPhaseChanged: if (tells(phase)) {
        said = phase;
    }

    opacity: telling ? 1 : 0
    visible: opacity > 0
    clip: true
    Behavior on opacity {
        enabled: !Hale.Look.still
        NumberAnimation { duration: Hale.Look.slow }
    }

    Hale.Ring {
        x: halo.width * 0.6146 - halo.radius
        y: halo.height * 0.6481 - halo.radius
        size: 2 * halo.radius
        color: Hale.Look.faint(halo.ink, 0.8)
        phase: halo.said === "working" ? "idle" : halo.said
    }
    Loader {
        anchors.fill: parent
        active: halo.visible && halo.said === "working" && GraphicsInfo.api !== GraphicsInfo.Software
        sourceComponent: Arc {
            id: arc
            // the one that is laid over what is there
            day: true
            ink: halo.ink
            pixel: arc.Screen.devicePixelRatio
            radius: halo.radius * pixel
            centre: Qt.point(halo.width * 0.6146 * pixel, halo.height * 0.6481 * pixel)
            size: Qt.size(halo.width * pixel, halo.height * pixel)
            foot: Hale.Look.above ? 1 : Hale.Look.stripHeight * pixel
        }
    }
}
