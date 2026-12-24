/*
    A piece of the desktop at a place on the screen. What is asked for here is only a wish: the filter
    outside decides about layer, size and keyboard, whatever stands in this file or in a widget.
*/
import QtQuick
import org.kde.layershell as LayerShell

Window {
    id: surface

    property bool above: false
    property bool passes: false // clicks go to what lies below
    property point at: Qt.point(0, 0)

    readonly property var edges: ({ left: at.x, top: at.y, right: 0, bottom: 0 })

    color: "transparent"
    flags: Qt.FramelessWindowHint | (passes ? Qt.WindowTransparentForInput : 0)

    LayerShell.Window.scope: "hale-widget"
    LayerShell.Window.layer: above ? LayerShell.Window.LayerTop : LayerShell.Window.LayerBottom
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorLeft
    LayerShell.Window.margins: edges
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.activateOnShow: false
}
