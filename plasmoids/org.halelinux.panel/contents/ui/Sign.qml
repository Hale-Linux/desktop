/*
    A small drawing that can be pressed. Its meaning is told by a tooltip and to a screen reader.
*/
import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.core as PlasmaCore

Item {
    id: sign

    property alias drawing: glyph.name
    property string text
    property int size: 20
    // its ground is seen also at rest
    property bool solid: false
    property bool on: false
    // the main one of its place
    property bool filled: false
    signal triggered

    implicitWidth: 36
    implicitHeight: 36
    activeFocusOnTab: enabled && visible
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: sign.triggered()
    Keys.onReturnPressed: sign.triggered()
    Keys.onSpacePressed: sign.triggered()

    Hale.Plate {
        anchors.fill: parent
        warm: area.containsMouse
        solid: sign.solid
        on: sign.on
        focused: sign.activeFocus
    }
    Rectangle {
        visible: sign.filled
        anchors { fill: parent; margins: sign.activeFocus ? 3 : 0 }
        radius: Math.min(Hale.Look.soft, height / 2)
        color: Hale.Look.block
    }
    Hale.Glyph {
        id: glyph
        anchors.centerIn: parent
        size: sign.size
        color: sign.filled ? Hale.Look.blockInk : area.containsMouse || sign.activeFocus ? Hale.Look.text : Hale.Look.text2
    }
    PlasmaCore.ToolTipArea {
        anchors.fill: parent
        mainText: sign.text
        textFormat: Text.PlainText
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: sign.triggered()
        }
    }
}
