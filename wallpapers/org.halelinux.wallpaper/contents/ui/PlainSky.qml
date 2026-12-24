/*
    The sky for a screen that is drawn without any graphics interface: one colour and a thin ring.
*/
import QtQuick
import org.halelinux.desktop as Hale

Rectangle {
    id: sky

    property bool day: false
    readonly property real radius_: Math.min(height * 0.5556, width * 0.46)

    readonly property var stops: day ? null : Hale.Look.nightTint

    clip: true
    gradient: stops ? tint : null
    Gradient {
        id: tint
        GradientStop { position: 0; color: sky.stops?.top ?? sky.color }
        GradientStop { position: 0.58; color: sky.stops?.middle ?? sky.color }
        GradientStop { position: 1; color: sky.stops?.bottom ?? sky.color }
    }
    color: day ? Hale.Look.daySky.middle : Hale.Look.nightSky

    Rectangle {
        x: sky.width * 0.6146 - sky.radius_
        y: sky.height * 0.6481 - sky.radius_
        width: 2 * sky.radius_
        height: width
        radius: sky.radius_
        color: "transparent"
        antialiasing: true
        border { width: 2; color: sky.day ? Hale.Look.dayRing : sky.stops?.crest ?? "#7D7466" }
    }
    // the haze above the strip
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Hale.Look.stripHeight * 3
        gradient: Gradient {
            GradientStop { position: 0; color: Hale.Look.faint(sky.color, 0) }
            GradientStop { position: 0.66; color: sky.color }
        }
    }
}
