/*
    One application in the sheet: its icon and below it its name.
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
    readonly property int size: Hale.Look.lineMarks ? 40 : 48
    readonly property real room: parent?.width ?? 0
    readonly property int across: Math.max(3, Math.floor(room / Hale.Look.type(130)))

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
    width: Math.floor(room / across)
    // two lines only where one of the neighbours needs them would make rows of different height
    height: 12 + size + 8 + 2 * measure.height + 4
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

    FontMetrics {
        id: measure
        font: name.font
    }
    Hale.Plate {
        anchors { fill: parent; margins: 2 }
        warm: area.containsMouse
        on: tile.marked
    }
    Hale.AppMark {
        y: 12
        anchors.horizontalCenter: parent.horizontalCenter
        size: tile.size
        application: tile.app
        icon: tile.model.decoration
        color: tile.marked || area.containsMouse ? Hale.Look.text : Hale.Look.text2
        lively: tile.marked || area.containsMouse
    }
    Hale.Copy {
        id: name
        y: 12 + tile.size + 8
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 12
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        maximumLineCount: 2
        lineHeight: 1
        elide: Text.ElideRight
        size: 15
        color: Hale.Look.text
        text: tile.title
        Accessible.ignored: true
    }
    MouseArea {
        id: area
        anchors { fill: parent; margins: 2 }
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
