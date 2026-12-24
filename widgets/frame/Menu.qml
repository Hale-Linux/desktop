// What somebody can do with a widget: a small sheet beside the pointer.
pragma ComponentBehavior: Bound

import QtQuick

Surface {
    id: menu

    required property var look
    // [what it is called, what it does]
    property var choices: []
    readonly property int row: Math.round(34 * look.scale)
    readonly property int widest: Math.ceil(choices.reduce((most, choice) => Math.max(most, metrics.advanceWidth(choice[0])), 140)) + 40

    signal chosen(string what)
    signal left

    width: widest + 2
    height: row * choices.length + 14
    visible: true

    FontMetrics {
        id: metrics
        font { family: menu.look.textFont; pixelSize: Math.round(14 * menu.look.scale) }
    }
    Rectangle {
        anchors.fill: parent
        color: menu.look.sheet
        border { width: 1; color: menu.look.border }
        radius: Math.min(8, menu.look.radius)
    }
    Column {
        x: 1
        y: 7
        Repeater {
            model: menu.choices
            delegate: Rectangle {
                id: choice
                required property var modelData
                width: menu.widest
                height: menu.row
                color: over.hovered ? menu.look.hover : "transparent"
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 16
                    text: choice.modelData[0]
                    textFormat: Text.PlainText
                    color: menu.look.text
                    font: metrics.font
                }
                HoverHandler { id: over }
                TapHandler { onTapped: menu.chosen(choice.modelData[1]) }
            }
        }
    }
    HoverHandler { id: inside }
    Timer {
        interval: 4000
        running: !inside.hovered
        onTriggered: menu.left()
    }
}
