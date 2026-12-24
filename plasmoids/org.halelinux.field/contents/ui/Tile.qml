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
    readonly property int column: Hale.Look.type(180)
    // a colourful icon needs more room than a line drawing to look its size
    readonly property int size: Hale.Look.lineMarks ? 24 : 32

    readonly property bool markable: true
    readonly property bool marked: cursor.at === tile
    readonly property string app: String(model.favoriteId ?? "")
    readonly property string title: String(model.display ?? "")
    readonly property string meaning: String(model.description ?? "")
    property TileMenu menu: null
    signal triggered
    signal opened

    // lets go of the pointer when a menu takes it, see AppButton
    enabled: menu === null
    // A long name takes two places instead of being cut off.
    width: name.implicitWidth + size + 12 + 12 > column ? 2 * column : column
    height: Math.max(52, Hale.Look.type(40))
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.description: meaning
    Accessible.onPressAction: tile.triggered()

    onTriggered: if (source.trigger(index, "", null)) {
        opened();
    }

    function showMenu(): void {
        if (library !== null && app !== "" && menu === null) {
            menu = menuFactory.createObject(tile) as TileMenu;
            menu.popUp();
        }
    }

    Hale.AppMark {
        id: mark
        size: tile.size
        anchors.verticalCenter: parent.verticalCenter
        application: tile.app
        icon: tile.model.decoration
        color: tile.marked || area.containsMouse ? Hale.Look.text : Hale.Look.text2
        lively: tile.marked || area.containsMouse
    }
    Hale.Copy {
        id: name
        anchors { left: mark.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
        width: Math.min(implicitWidth, tile.width - tile.size - 12 - 12)
        elide: Text.ElideRight
        color: tile.marked || area.containsMouse ? Hale.Look.text : Hale.Look.text2
        text: tile.title
        Accessible.ignored: true
    }
    Rectangle {
        visible: tile.marked
        x: -7
        y: parent.height - height - 2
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
            } else {
                tile.showMenu();
            }
        }
        onPressAndHold: Qt.callLater(tile.showMenu)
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
