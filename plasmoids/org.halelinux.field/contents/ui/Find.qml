/*
    One thing the search found, or the row for Memo. The marked one says what Enter will do.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: find

    // the name of the group above its first row
    property string group
    property string title
    property string detail
    property string verb: Hale.Words.open
    property bool marked: false
    // something of its own instead of the detail; it may take a good third of the row
    property Item aside: null
    readonly property real besides: aside?.visible ? Math.min(aside.implicitWidth, width * 0.36) + 20 : 0
    default property alias sign: sign.data
    property int lead: 4
    readonly property int above: group !== "" ? caption.y + caption.height + 4 : 0
    readonly property bool warm: marked || area.containsMouse
    signal triggered

    height: above + place.height
    Accessible.role: Accessible.ListItem
    Accessible.name: title + (detail !== "" ? ", " + detail : "")
    Accessible.selected: marked
    Accessible.onPressAction: find.triggered()

    Hale.Copy {
        id: caption
        visible: find.group !== ""
        x: 12
        // further from the group before than from its own rows
        y: find.lead
        width: parent.width - 24
        elide: Text.ElideRight
        size: 13
        weight: Font.DemiBold
        color: Hale.Look.text3
        text: find.group
        Accessible.ignored: true
    }
    Hale.Plate {
        id: place
        y: find.above
        width: parent.width
        height: Math.max(46, Hale.Look.type(42))
        warm: area.containsMouse
        on: find.marked
    }
    Item {
        id: sign
        x: 12
        width: 28
        height: 28
        anchors.verticalCenter: place.verticalCenter
    }
    Hale.Copy {
        id: name
        readonly property real most: hint.x - x - 20 - find.besides
        anchors { left: sign.right; leftMargin: 14; verticalCenter: place.verticalCenter }
        width: Math.min(implicitWidth, most)
        elide: Text.ElideRight
        color: Hale.Look.text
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
        x: find.width - 12 - (visible ? width : 0)
        anchors.verticalCenter: place.verticalCenter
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
    MouseArea {
        id: area
        anchors.fill: place
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: find.triggered()
    }
}
