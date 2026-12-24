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
    // how much of the strip they cover at each end
    property real coveredLeft: 0
    property real coveredRight: 0

    clip: true

    function measure(): void {
        const covered = atLeft => {
            let most = 0;
            for (let i = 0; i < ends.count; ++i) {
                const end = ends.itemAt(i) as End;
                most = Math.max(most, end && end.atLeft === atLeft ? end.covers : 0);
            }
            return most;
        };
        coveredLeft = covered(true);
        coveredRight = covered(false);
    }

    Repeater {
        id: ends
        model: papers.widgets
        delegate: End {}
    }

    component End: Item {
        id: end

        required property var modelData
        readonly property var widget: papers.strip.itemFor(modelData)
        // a sheet, for widgets that have one
        readonly property var sheet: widget?.sheet ?? null
        readonly property bool atLeft: sheet !== null && sheet.stand === Hale.Sheet.Stand.Left
        readonly property real covers: visible ? Math.round(sheet.paperWidth) : 0
        onCoversChanged: papers.measure()

        visible: sheet !== null && sheet.joined === true && sheet.rise > 0
        width: papers.width
        height: papers.height - Hale.Look.below
        clip: true

        Hale.SheetPaper {
            visible: end.visible
            // the side panel slides in, the others rise
            readonly property bool slides: end.sheet?.slides === true
            x: slides ? -Math.round((1 - end.sheet.rise) * width) : end.atLeft ? 0 : end.width - width
            y: end.height - height
            width: end.sheet ? Math.round(end.sheet.paperWidth) : 0
            height: end.sheet ? Math.round(end.sheet.standing * (slides ? 1 : end.sheet.rise)) : 0
            leftEdge: !end.atLeft
            rightEdge: end.atLeft
        }
    }
}
