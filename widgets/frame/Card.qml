/*
    What a widget stands on: its corners, ground, border and shadow. The software renderer has no blur,
    so the shadow is a few forms laid over each other.
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import "Form.js" as Form

Item {
    id: card

    required property var form
    readonly property real most: Math.min(width, height) / 2
    readonly property var line: Form.line(form.angle, width, height)
    readonly property int stops: form.colors.length

    function corner(at: int, wider: real): real {
        return Math.max(0, Math.min(card.most, card.form.corners[at]) + wider);
    }

    Repeater {
        model: card.form.shadow.size > 0 && card.form.opacity > 0 ? 14 : 0
        delegate: Rectangle {
            required property int index
            readonly property real wider: card.form.shadow.size * (0.7 - index / 14)
            x: card.form.shadow.x - wider
            y: card.form.shadow.y - wider
            width: card.width + 2 * wider
            height: card.height + 2 * wider
            topLeftRadius: card.corner(0, wider)
            topRightRadius: card.corner(1, wider)
            bottomRightRadius: card.corner(2, wider)
            bottomLeftRadius: card.corner(3, wider)
            color: card.form.shadow.color
            opacity: card.form.shadow.opacity / 9
        }
    }

    Shape {
        anchors.fill: parent
        visible: card.form.opacity > 0
        opacity: card.form.opacity
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: card.line.x1; y1: card.line.y1; x2: card.line.x2; y2: card.line.y2
                GradientStop { position: 0; color: card.form.colors[0] }
                // with two colours the ones between are the last one at the end
                GradientStop { position: card.stops > 2 ? 1 / (card.stops - 1) : 1; color: card.form.colors[1] }
                GradientStop { position: card.stops > 3 ? 2 / 3 : 1; color: card.form.colors[Math.min(card.stops - 1, 2)] }
                GradientStop { position: 1; color: card.form.colors[card.stops - 1] }
            }
            PathRectangle {
                width: card.width
                height: card.height
                topLeftRadius: card.corner(0, 0)
                topRightRadius: card.corner(1, 0)
                bottomRightRadius: card.corner(2, 0)
                bottomLeftRadius: card.corner(3, 0)
            }
        }
    }

    Shape {
        id: edge
        readonly property real half: card.form.border.width / 2
        anchors.fill: parent
        visible: card.form.border.width > 0 && card.form.opacity > 0
        ShapePath {
            strokeColor: card.form.border.color
            strokeWidth: card.form.border.width
            fillColor: "transparent"
            PathRectangle {
                x: edge.half
                y: edge.half
                width: card.width - 2 * edge.half
                height: card.height - 2 * edge.half
                topLeftRadius: card.corner(0, -edge.half)
                topRightRadius: card.corner(1, -edge.half)
                bottomRightRadius: card.corner(2, -edge.half)
                bottomLeftRadius: card.corner(3, -edge.half)
            }
        }
    }
}
