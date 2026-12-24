/*
    A picture in small. One in the composer can be taken out again.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: preview

    property string path
    property int size: 64
    property bool removable: false
    signal removed

    width: size
    height: size
    activeFocusOnTab: removable
    Accessible.role: removable ? Accessible.Button : Accessible.Graphic
    Accessible.name: removable ? Hale.Words.takeOut + ": " + path.replace(/^.*\//, "") : Hale.Words.picture
    Accessible.onPressAction: preview.removed()
    Keys.onDeletePressed: if (removable) {
        preview.removed();
    }
    Keys.onReturnPressed: if (removable) {
        preview.removed();
    }

    Rectangle {
        anchors.fill: parent
        radius: Hale.Look.radius
        color: Hale.Look.raised
    }
    Image {
        anchors { fill: parent; margins: 1 }
        source: "file://" + preview.path.split("/").map(encodeURIComponent).join("/")
        sourceSize: Qt.size(2 * preview.size, 2 * preview.size)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }
    Rectangle {
        anchors.fill: parent
        radius: Hale.Look.radius
        color: "transparent"
        border { width: preview.activeFocus ? 2 : 1; color: preview.activeFocus ? Hale.Look.accent : Hale.Look.border }
    }
    Rectangle {
        visible: preview.removable && (area.containsMouse || preview.activeFocus)
        anchors { right: parent.right; top: parent.top; margins: 4 }
        width: 20
        height: 20
        radius: 10
        color: Hale.Look.block
        Hale.Glyph {
            anchors.centerIn: parent
            size: 14
            stroke: 2
            color: Hale.Look.blockInk
            name: "close"
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: preview.removable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: preview.removed()
    }
}
