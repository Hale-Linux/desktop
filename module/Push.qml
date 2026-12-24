/*
    A button with a drawing, a word or both. The one main action of a page is filled, see Block.qml.
*/
import QtQuick

Item {
    id: push

    property alias drawing: glyph.name
    property string text
    property int size: 14
    // beside what is in it
    property int pad: 14
    // only the drawing is seen
    property bool bare: false
    property bool solid: true
    property bool on: false
    property bool marked: activeFocus
    readonly property bool warm: area.containsMouse
    signal triggered

    implicitWidth: bare ? 36 : pad + (glyph.visible ? glyph.size + 8 : 0) + Math.ceil(label.implicitWidth) + pad
    implicitHeight: Math.max(36, label.implicitHeight + 16)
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
        x: push.bare ? (push.width - width) / 2 : push.pad
        y: (push.height - height) / 2
        color: push.warm || push.marked ? Look.text : Look.text2
    }
    Copy {
        id: label
        visible: !push.bare
        x: glyph.visible ? glyph.x + glyph.size + 8 : push.pad
        y: (push.height - height) / 2
        width: push.width - x - (push.pad - 2)
        elide: Text.ElideRight
        size: push.size
        weight: Font.Medium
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
