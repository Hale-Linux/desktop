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
    signal triggered

    implicitWidth: size + 8
    implicitHeight: size + 8
    activeFocusOnTab: enabled && visible
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: sign.triggered()
    Keys.onReturnPressed: sign.triggered()
    Keys.onSpacePressed: sign.triggered()

    Hale.Glyph {
        id: glyph
        anchors.centerIn: parent
        size: sign.size
        color: area.containsMouse || sign.activeFocus ? Hale.Look.text : Hale.Look.text3
    }
    Rectangle {
        visible: sign.activeFocus
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 2 }
        height: Hale.Look.line
        color: Hale.Look.accent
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
