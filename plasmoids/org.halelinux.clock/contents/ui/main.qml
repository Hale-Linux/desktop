/*
    The time in the left corner. A click opens the month.
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.halelinux.desktop as Hale
import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    property Hale.Sheet sheet: null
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

    fullRepresentation: Item {
        id: corner

        Layout.minimumWidth: time.implicitWidth
        Layout.preferredWidth: time.implicitWidth
        Layout.preferredHeight: Hale.Look.stripHeight

        Accessible.role: Accessible.Button
        Accessible.name: Hale.Words.clock + ", " + time.text
        Accessible.onPressAction: root.toggle()
        activeFocusOnTab: true
        Keys.onReturnPressed: root.toggle()
        Keys.onSpacePressed: root.toggle()

        Hale.Copy {
            id: time
            y: corner.height - Hale.Look.below - Hale.Look.wordBase - baselineOffset
            weight: Font.Medium
            color: area.containsMouse || (root.sheet?.wanted ?? false) ? Hale.Look.text : Hale.Look.text2
            text: Qt.locale().toString(root.now, Qt.locale().timeFormat(Locale.ShortFormat))
        }
        Rectangle {
            visible: (root.sheet?.wanted ?? false) || corner.activeFocus
            anchors { left: time.left; right: time.right; margins: -7 }
            y: corner.height - Hale.Look.below - height
            height: Hale.Look.heavy
            color: Hale.Look.accent
        }
        MouseArea {
            id: area
            anchors { fill: parent; leftMargin: -12; rightMargin: -12 }
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggle()
        }
    }

    Component {
        id: paper
        Hale.Sheet {
            stand: Hale.Sheet.Stand.Left
            area: Plasmoid.containment.screenGeometry
            id: standing
            readonly property int side: Hale.Look.corner(area.width)
            paperWidth: 2 * side + 308
            paperHeight: Math.round(month.implicitHeight) + 32 + Hale.Look.stripHeight
            onOpened: {
                month.home();
                month.forceActiveFocus();
            }

            Month {
                id: month
                anchors { left: parent.left; leftMargin: standing.side; right: parent.right; rightMargin: standing.side; top: parent.top; topMargin: 32 }
                now: root.now
                onLeave: standing.close()
            }
        }
    }
}
