/*
    One application in the sheet: its mark and its name.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: tile

    required property int index
    required property var model
    // the kicker model this row comes from
    required property var source
    required property Cursor cursor
    property Library library: null
    readonly property int column: 180

    readonly property bool markable: true
    readonly property bool marked: cursor.at === tile
    readonly property string app: String(model.favoriteId ?? "")
    readonly property string title: String(model.display ?? "")
    readonly property string meaning: String(model.description ?? "")
    signal triggered
    signal opened

    // A long name takes two places instead of being cut off.
    width: name.implicitWidth + 24 + 12 + 12 > column ? 2 * column : column
    height: 40
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.description: meaning
    Accessible.onPressAction: tile.triggered()

    onTriggered: if (source.trigger(index, "", null)) {
        opened();
    }

    Hale.AppMark {
        id: mark
        anchors.verticalCenter: parent.verticalCenter
        application: tile.app
        icon: tile.model.decoration
        color: tile.marked || area.containsMouse ? Hale.Look.text : Hale.Look.text2
        lively: tile.marked || area.containsMouse
    }
    Hale.Copy {
        id: name
        anchors { left: mark.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
        width: Math.min(implicitWidth, tile.width - 24 - 12 - 12)
        elide: Text.ElideRight
        color: tile.marked || area.containsMouse ? Hale.Look.text : Hale.Look.text2
        text: tile.title
        Accessible.ignored: true
    }
    Rectangle {
        visible: tile.marked
        x: -7
        y: parent.height - height
        width: name.x + name.width + 14
        height: Hale.Look.heavy
        color: Hale.Look.accent
    }
    MouseArea {
        id: area
        anchors { fill: parent; leftMargin: -8; rightMargin: 8 }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onContainsMouseChanged: if (containsMouse) {
            tile.cursor.under = tile;
        } else if (tile.cursor.under === tile) {
            tile.cursor.under = null;
        }
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) {
                tile.triggered();
            } else if (tile.library !== null && tile.app !== "") {
                (menuFactory.createObject(tile) as TileMenu).popUp();
            }
        }
    }
    Component {
        id: menuFactory
        TileMenu {
            visualParent: tile
            library: tile.library
            source: tile.source
            row: tile.index
            app: tile.app
            actions: tile.model.hasActionList ? tile.model.actionList : []
            onOpened: tile.opened()
        }
    }
}
