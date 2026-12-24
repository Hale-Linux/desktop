/*
    The time in the left corner. A click opens the month.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    property Hale.Sheet sheet: null
    // the strip on the screen, from the strip
    property rect bar
    property date now: new Date()

    preferredRepresentation: fullRepresentation

    function toggle(): void {
        if (!sheet) {
            sheet = paper.createObject(root) as Hale.Sheet;
        }
        sheet.toggle();
    }

    Plasmoid.onActivated: toggle()

    // Plasma says when a minute begins. The time itself comes from here: while the time zone of the
    // system is unknown, Plasma's own is a second late, and so a whole minute on the strip.
    PlasmaClock.Clock {
        onTimeChanged: root.now = new Date()
        onTimeZoneChanged: {
            Date.timeZoneUpdated();
            root.now = new Date();
        }
    }

    fullRepresentation: Hale.Word {
        Accessible.name: Hale.Words.clock + ", " + text
        weight: Font.Medium
        tip: Hale.Words.calendar
        text: Hale.Format.clock(root.now, Hale.Look.strip.clock, Hale.Look.strip.date, Qt.locale())
        open: root.sheet?.wanted ?? false
        onTriggered: root.toggle()
    }

    Component {
        id: paper
        Hale.Sheet {
            stand: Hale.Sheet.Stand.Left
            area: Plasmoid.containment.screenGeometry
            bar: root.bar
            id: standing
            readonly property int side: 24
            paperWidth: Math.min(area.width, 2 * side + Math.max(308, Hale.Look.type(308)))
            paperHeight: Math.round(month.implicitHeight) + 2 * side
            onOpened: {
                month.home();
                month.forceActiveFocus();
            }

            Month {
                id: month
                anchors { left: parent.left; leftMargin: standing.side; right: parent.right; rightMargin: standing.side; top: parent.top; topMargin: standing.side }
                now: root.now
                room: standing.area.height - Hale.Look.stripHeight - 80
                onLeave: standing.close()
            }
        }
    }
}
