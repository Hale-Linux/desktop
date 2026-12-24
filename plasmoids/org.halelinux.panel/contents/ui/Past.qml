/*
    One chat in a list, with the day it was last used. It is deleted here, after a second question.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: past

    required property var one
    property bool now: false
    // whose chat it is, where there is more than one assistant
    property string owner: ""
    property bool deletable: false
    property bool sure: false
    readonly property bool warm: area.containsMouse || activeFocus || gone.activeFocus || gone.hovered
    signal triggered
    signal removed

    height: Math.max(44, Hale.Look.type(40))
    activeFocusOnTab: true
    onWarmChanged: if (!warm) {
        sure = false;
    }
    Accessible.role: Accessible.ListItem
    Accessible.name: name.text + ", " + when.text
    Accessible.selected: now
    Accessible.onPressAction: past.triggered()
    Keys.onReturnPressed: past.triggered()
    Keys.onSpacePressed: past.triggered()
    Keys.onDeletePressed: if (deletable) {
        if (sure) {
            past.removed();
        }
        sure = true;
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: past.triggered()
    }
    Hale.Copy {
        id: name
        anchors { left: parent.left; right: gone.visible ? gone.left : when.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
        elide: Text.ElideRight
        size: 15
        weight: past.now ? Font.Medium : Font.Normal
        color: past.warm || past.now ? Hale.Look.text : Hale.Look.text2
        text: String(past.one.title ?? "") || Hale.Words.newChat
        Accessible.ignored: true
    }
    Hale.Copy {
        id: when
        visible: !gone.visible
        anchors { right: parent.right; baseline: name.baseline }
        size: 13
        color: Hale.Look.text3
        text: (past.owner === "" ? "" : past.owner + "  ·  ") + Hale.Format.ago(Number(past.one.time ?? 0), Date.now(), Qt.locale(), Hale.Words.yesterday)
        Accessible.ignored: true
    }
    Hale.TextAction {
        id: gone
        readonly property bool hovered: hover.hovered
        visible: past.deletable && past.warm
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        size: 14
        ink: past.sure ? Hale.Look.red : Hale.Look.text3
        text: past.sure ? Hale.Words.surelyDelete : Hale.Words.remove
        onTriggered: {
            if (past.sure) {
                past.removed();
            } else {
                past.sure = true;
            }
        }
        HoverHandler {
            id: hover
        }
    }
    Rectangle {
        visible: past.now || past.activeFocus
        anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 2 }
        width: Math.min(name.implicitWidth, name.width)
        height: past.now ? Hale.Look.heavy : Hale.Look.line
        color: Hale.Look.accent
    }
}
