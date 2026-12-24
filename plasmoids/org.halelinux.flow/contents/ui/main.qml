/*
    The word at the right end of the strip. A small open ring stands before it while something
    waits for the person. A click opens the stream.
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.halelinux.desktop as Hale
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    property Hale.Sheet sheet: null
    // the strip on the screen, from the strip
    property rect bar
    readonly property bool waiting: Hale.Session.pending > 0 || Hale.Session.phase === "waiting"

    preferredRepresentation: fullRepresentation

    function toggle(): void {
        if (!sheet) {
            sheet = paper.createObject(root) as Hale.Sheet;
        }
        sheet.toggle();
    }

    Plasmoid.onActivated: toggle()

    fullRepresentation: Item {
        id: corner

        Layout.minimumWidth: row.implicitWidth
        Layout.preferredWidth: row.implicitWidth
        Layout.preferredHeight: Hale.Look.stripHeight

        Accessible.role: Accessible.Button
        Accessible.name: root.waiting ? word.text + ", " + Hale.Words.waiting : word.text
        Accessible.onPressAction: root.toggle()
        activeFocusOnTab: true
        Keys.onReturnPressed: root.toggle()
        Keys.onSpacePressed: root.toggle()

        Row {
            id: row
            y: Hale.Look.wordY(corner.height, word.baselineOffset)
            spacing: 9

            Hale.Ring {
                visible: root.waiting
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                stroke: 1.75
                phase: "waiting"
            }
            Hale.Copy {
                id: word
                onStrip: true
                color: area.containsMouse || (root.sheet?.wanted ?? false) ? Hale.Look.text : Hale.Look.text2
                text: Hale.Words.flow
            }
        }
        Rectangle {
            visible: root.sheet?.wanted ?? false
            anchors { left: row.left; right: row.right; margins: -7 }
            y: Hale.Look.lineY(corner.height, height)
            height: Hale.Look.heavy
            color: Hale.Look.accent
        }
        MouseArea {
            id: area
            anchors { fill: parent; leftMargin: -8; rightMargin: -12 }
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggle()
        }
    }

    Component {
        id: paper
        Hale.Sheet {
            id: standing
            stand: Hale.Sheet.Stand.Right
            area: Plasmoid.containment.screenGeometry
            bar: root.bar
            paperWidth: Math.min(Hale.Look.type(520), area.width * 0.45)
            paperHeight: Math.min(stream.anchors.topMargin + stream.wanted + stripPart, Math.max(420, Math.min(Hale.Look.type(680), area.height * (Hale.Look.textScale > 1.2 ? 0.85 : 0.64))))
            onOpened: {
                stream.active = true;
                stream.forceActiveFocus();
            }
            onClosed: stream.active = false

            Stream {
                id: stream
                anchors { fill: parent; leftMargin: 34; rightMargin: Hale.Look.corner(standing.area.width); topMargin: 30 }
                onLeave: standing.close()
            }
        }
    }
}
