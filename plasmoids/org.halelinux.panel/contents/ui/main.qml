/*
    The word beside the clock that opens the side panel, in which one talks to Memo.
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.halelinux.desktop as Hale
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    property Side sheet: null
    // the strip on the screen, from the strip
    property rect bar

    preferredRepresentation: fullRepresentation

    function toggle(): void {
        if (!sheet) {
            sheet = paper.createObject(root) as Side;
        }
        sheet.toggle();
    }

    Plasmoid.onActivated: toggle()

    fullRepresentation: Item {
        id: corner

        Layout.minimumWidth: word.implicitWidth
        Layout.preferredWidth: word.implicitWidth
        Layout.preferredHeight: Hale.Look.stripHeight

        Accessible.role: Accessible.Button
        Accessible.name: Hale.Words.talk
        Accessible.onPressAction: root.toggle()
        activeFocusOnTab: true
        Keys.onReturnPressed: root.toggle()
        Keys.onSpacePressed: root.toggle()

        Hale.Copy {
            id: word
            onStrip: true
            y: Hale.Look.wordY(corner.height, baselineOffset)
            color: area.containsMouse || (root.sheet?.wanted ?? false) ? Hale.Look.text : Hale.Look.text2
            text: "Memo"
            Accessible.ignored: true
        }
        Rectangle {
            visible: root.sheet?.wanted ?? false
            anchors { left: word.left; right: word.right; margins: -7 }
            y: Hale.Look.lineY(corner.height, height)
            height: Hale.Look.heavy
            color: Hale.Look.accent
        }
        MouseArea {
            id: area
            anchors { fill: parent; leftMargin: -8; rightMargin: -8 }
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggle()
        }
    }

    Component {
        id: paper
        Side {
            area: Plasmoid.containment.screenGeometry
            bar: root.bar
            Component.onCompleted: told = Array.from(Plasmoid.configuration.told)
            onToldChanged: if (told.join() !== Array.from(Plasmoid.configuration.told).join()) {
                Plasmoid.configuration.told = told;
            }
        }
    }
}
