/*
    A button with a drawing, a word or both. The one main action of a page is filled, see Block.qml.
*/
import QtQuick

Item {
    id: push

    property alias drawing: glyph.name
    property string text
    property int size: 14
    // the drawing above the word
    property bool stacked: false
    // only the drawing is seen
    property bool bare: false
    property bool solid: true
    property bool on: false
    property bool marked: activeFocus
    readonly property bool warm: area.containsMouse
    signal triggered

    implicitWidth: bare ? 36 : stacked ? label.implicitWidth + 16
        : 14 + (glyph.visible ? glyph.size + 8 : 0) + label.implicitWidth + 14
    implicitHeight: stacked ? glyph.size + label.implicitHeight + 22 : Math.max(36, label.implicitHeight + 16)
    activeFocusOnTab: enabled && visible
    opacity: enabled ? 1 : 0.5

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.focusable: true
    Accessible.onPressAction: push.triggered()
    Keys.onReturnPressed: push.triggered()
    Keys.onEnterPressed: push.triggered()
    Keys.onSpacePressed: push.triggered()

    Plate {
        anchors.fill: parent
        warm: push.warm
        solid: push.solid
        on: push.on
        focused: push.marked
    }
    Glyph {
        id: glyph
        visible: name !== ""
        size: 20
        x: push.bare || push.stacked ? (push.width - width) / 2 : 14
        y: push.stacked ? 8 : (push.height - height) / 2
        color: push.warm || push.marked ? Look.text : Look.text2
    }
    Copy {
        id: label
        visible: !push.bare
        x: push.stacked ? 4 : glyph.visible ? glyph.x + glyph.size + 8 : 14
        y: push.stacked ? glyph.y + glyph.size + 5 : (push.height - height) / 2
        width: push.width - x - (push.stacked ? 4 : 10)
        horizontalAlignment: push.stacked ? Text.AlignHCenter : Text.AlignLeft
        elide: Text.ElideRight
        size: push.size
        weight: push.stacked ? Font.Normal : Font.Medium
        color: push.warm || push.marked ? Look.text : Look.text2
        text: push.text
        Accessible.ignored: true
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: push.triggered()
    }
}
