/*
    The word at the right end of the strip. A small open ring stands before it while something
    waits for the person. A click opens the stream.
*/
pragma ComponentBehavior: Bound

import QtQuick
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

    fullRepresentation: Hale.Word {
        Accessible.name: root.waiting ? text + ", " + Hale.Words.waiting : text
        text: Hale.Words.flow
        // the open ring takes its place while something waits
        drawing: root.waiting ? "" : "stream"
        open: root.sheet?.wanted ?? false
        onTriggered: root.toggle()

        Hale.Ring {
            visible: root.waiting
            size: 16
            stroke: 1.75
            phase: "waiting"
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
            paperHeight: Math.min(stream.anchors.topMargin + stream.anchors.bottomMargin + stream.wanted, Math.max(420, Math.min(Hale.Look.type(680), area.height * (Hale.Look.textScale > 1.2 ? 0.85 : 0.64))))
            onOpened: {
                stream.active = true;
                stream.forceActiveFocus();
            }
            onClosed: stream.active = false

            Stream {
                id: stream
                anchors { fill: parent; leftMargin: 24; rightMargin: 24; topMargin: 24; bottomMargin: 14 }
                onLeave: standing.close()
            }
        }
    }
}
