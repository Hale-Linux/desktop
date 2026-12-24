// The line that shows where a widget will stand. The widget itself waits: if it moved under the pointer,
// the pointer would seem to jump.
import QtQuick

Surface {
    id: ghost

    property color ink
    property real corner: 5

    passes: true
    visible: true

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(ghost.ink, 0.08)
        border { width: 2; color: ghost.ink }
        radius: ghost.corner
    }
}
