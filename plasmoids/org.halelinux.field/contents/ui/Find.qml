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
    // something of its own instead of the detail, always seen as a whole
    property Item aside: null
    readonly property real besides: aside?.visible ? Math.min(aside.implicitWidth, width * 0.36) + 20 : 0
    default property alias sign: sign.data
    readonly property int column: Hale.Look.type(176)
    readonly property bool warm: marked || area.containsMouse
    signal triggered

    height: Math.max(44, Hale.Look.type(40))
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
        width: 28
        height: 28
        anchors.verticalCenter: parent.verticalCenter
    }
    Hale.Copy {
        id: name
        readonly property real most: hint.x - x - 20 - find.besides
        anchors { left: sign.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
        width: Math.min(implicitWidth, most)
        elide: Text.ElideRight
        color: find.warm ? Hale.Look.text : Hale.Look.text2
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
    Binding {
        target: find.aside
        when: find.aside !== null
        property: "z"
        value: 1
    }
    Binding {
        target: find.aside
        when: find.aside !== null
        property: "x"
        value: hint.x - find.besides
    }
    Binding {
        target: find.aside
        when: find.aside !== null
        property: "width"
        value: find.besides - 20
    }
    Binding {
        target: find.aside
        when: find.aside !== null
        property: "y"
        value: name.y + name.baselineOffset - (find.aside?.baselineOffset ?? 0)
    }
    Row {
        id: hint
        x: find.width - (visible ? width : 0)
        anchors.verticalCenter: parent.verticalCenter
        visible: find.marked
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
        visible: find.marked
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
        cursorShape: Qt.PointingHandCursor
        onClicked: find.triggered()
    }
}
