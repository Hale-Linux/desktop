/*
    One row of the tables in the sheet: its name on the left, what belongs to it on the right.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: section

    property alias title: name.text
    default property alias content: area.data
    readonly property int column: Hale.Look.type(176)

    implicitHeight: Math.max(name.height, area.height)
    Accessible.role: Accessible.Grouping
    Accessible.name: title

    Hale.Copy {
        id: name
        width: section.column - 16
        height: Math.max(52, Hale.Look.type(40))
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        color: Hale.Look.text3
        Accessible.ignored: true
    }
    Item {
        id: area
        x: section.column
        width: section.width - section.column
        height: childrenRect.height
    }
}
