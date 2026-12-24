/*
    The word beside the clock that opens the side panel, in which one talks to Memo.
*/
pragma ComponentBehavior: Bound

import QtQuick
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

    fullRepresentation: Hale.Word {
        Accessible.name: Hale.Words.talk
        text: "Memo"
        drawing: "chat"
        tip: Hale.Words.talk
        open: root.sheet?.wanted ?? false
        onTriggered: root.toggle()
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
