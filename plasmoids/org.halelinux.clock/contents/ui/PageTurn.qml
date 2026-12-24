/*
    One of the two small arrows beside the name of the month.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: turn

    property alias name: arrow.name
    required property string label
    signal triggered

    width: 28
    height: 28
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: triggered()
    Keys.onReturnPressed: triggered()
    Keys.onSpacePressed: triggered()

    Hale.Plate {
        anchors.fill: parent
        warm: area.containsMouse
        solid: true
        focused: turn.activeFocus
    }
    Hale.Glyph {
        id: arrow
        anchors.centerIn: parent
        size: 18
        color: Hale.Look.text2
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: turn.triggered()
    }
}
