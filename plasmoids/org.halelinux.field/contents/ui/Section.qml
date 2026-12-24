/*
    A part of a list in the sheet: its name, and below it what belongs to it.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: section

    property alias title: name.text
    default property alias content: area.data
    readonly property bool named: title !== ""

    implicitHeight: area.y + area.height
    Accessible.role: Accessible.Grouping
    Accessible.name: title

    Hale.Copy {
        id: name
        visible: section.named
        width: parent.width
        elide: Text.ElideRight
        size: 14
        weight: Font.DemiBold
        color: Hale.Look.text3
        Accessible.ignored: true
    }
    Item {
        id: area
        y: section.named ? name.height + 6 : 0
        width: section.width
        height: childrenRect.height
    }
}
