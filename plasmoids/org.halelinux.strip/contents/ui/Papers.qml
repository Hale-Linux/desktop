/*
    The lower end of the sheets in the two corners. The sheet itself ends above the strip; this
    draws the same paper down to the line, behind the status icons and the words.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.plasmoid

Item {
    id: papers

    required property ContainmentItem strip
    property var widgets: []

    clip: true

    Repeater {
        model: papers.widgets
        delegate: Item {
            id: end

            required property var modelData
            readonly property var widget: papers.strip.itemFor(modelData)
            // a sheet, for widgets that have one
            readonly property var sheet: widget?.sheet ?? null
            readonly property bool atLeft: sheet !== null && sheet.stand === Hale.Sheet.Stand.Left

            visible: sheet !== null && sheet.rise > 0
            width: papers.width
            height: papers.height - Hale.Look.below
            clip: true

            Hale.SheetPaper {
                visible: end.visible
                x: end.atLeft ? 0 : end.width - width
                y: end.height - height
                width: end.sheet ? Math.round(end.sheet.paperWidth) : 0
                height: end.sheet ? Math.round(end.sheet.paperHeight * end.sheet.rise) : 0
                leftEdge: !end.atLeft
                rightEdge: end.atLeft
            }
        }
    }
}
