/*
    The ground of the field, closed or open: a place of a fixed size with the ring as its sign. While
    Memo works a light runs along its lower edge.
*/
import QtQuick
import org.halelinux.desktop as Hale

Rectangle {
    id: pill

    property bool warm: false
    // one types in it
    property bool lit: false
    readonly property int inset: 14 + ring.width + 10

    height: Hale.Look.placeHeight
    radius: Math.min(Hale.Look.soft, height / 2)
    color: Hale.Look.over(Hale.Look.sheet, Hale.Look.faint(Hale.Look.text, lit ? 0 : warm ? 0.09 : 0.04))
    border { width: lit ? 2 : 1; color: lit ? Hale.Look.accent : Hale.Look.over(Hale.Look.sheet, Hale.Look.border) }

    Hale.Ring {
        id: ring
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 18
        stroke: 1.75
        phase: Hale.Session.phase
    }
    Hale.RunningLight {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: pill.radius; rightMargin: pill.radius }
        runs: Hale.Session.phase === "working"
    }
}
