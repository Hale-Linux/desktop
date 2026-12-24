/*
    One thing the search found, or the row for Memo. The marked one says what Enter will do.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: find

    property string group
    property string title
    property string detail
    property string verb: Hale.Words.open
    property bool marked: false
    property bool able: true
    default property alias sign: sign.data
    readonly property int column: 176
    readonly property bool warm: marked || area.containsMouse
    signal triggered

    height: 40
    Accessible.role: Accessible.ListItem
    Accessible.name: title + (detail !== "" ? ", " + detail : "")
    Accessible.selected: marked
    Accessible.onPressAction: find.triggered()

    Hale.Copy {
        width: find.column - 16
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        color: Hale.Look.text3
        text: find.group
        Accessible.ignored: true
    }
    Item {
        id: sign
        x: find.column
        width: 24
        height: 24
        anchors.verticalCenter: parent.verticalCenter
    }
    Hale.Copy {
        id: name
        readonly property real most: hint.x - x - 20
        anchors { left: sign.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
        width: Math.min(implicitWidth, most)
        elide: Text.ElideRight
        color: !find.able ? Hale.Look.text3 : find.warm ? Hale.Look.text : Hale.Look.text2
        text: find.title
        Accessible.ignored: true
    }
    Hale.Copy {
        anchors { left: name.right; leftMargin: 14; baseline: name.baseline }
        width: Math.max(0, hint.x - x - 20)
        visible: find.detail !== "" && width > 60
        // of a path the end says more than the middle
        elide: /^[/~]/.test(find.detail) ? Text.ElideMiddle : Text.ElideRight
        size: 14
        color: Hale.Look.text3
        text: find.detail
        Accessible.ignored: true
    }
    Row {
        id: hint
        x: find.width - (visible ? width : 0)
        anchors.verticalCenter: parent.verticalCenter
        visible: find.marked && find.able
        spacing: 10
        Hale.Copy {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            text: find.verb
            Accessible.ignored: true
        }
        Hale.KeyCap {
            text: Hale.Words.enter
            Accessible.ignored: true
        }
    }
    Rectangle {
        visible: find.marked && find.able
        x: find.column - 7
        y: parent.height - height
        width: name.x + name.width + 14 - find.column
        height: Hale.Look.heavy
        color: Hale.Look.accent
    }
    MouseArea {
        id: area
        anchors { fill: parent; leftMargin: find.column - 8 }
        hoverEnabled: true
        enabled: find.able
        cursorShape: Qt.PointingHandCursor
        onClicked: find.triggered()
    }
}
