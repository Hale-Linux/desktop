/*
    When the icons of applications have to be drawn again.

    An icon of Kirigami is drawn again when the colours change, never because the theme of icons did.
    After a change of the icons alone it kept the old drawing until something else happened. The
    message of KDE about icons does not reach QML, as its watcher wants to know the sender. The one
    about colours, which KDE sends with every look, and a new design do reach it: some time after the
    last of them, when KDE has read its files (measured: within half a second), all icons are drawn
    once more, and once again for a slow computer.
*/
pragma Singleton

import QtQuick

Item {
    id: fresh

    // Whoever shows an icon draws it again.
    signal icons

    property list<int> waits: [900, 3000]
    property int turn: 0
    readonly property bool busy: later.running

    function soon(): void {
        turn = 0;
        later.restart();
    }

    Timer {
        id: later
        interval: fresh.waits[fresh.turn]
        onTriggered: {
            fresh.icons();
            if (fresh.turn + 1 < fresh.waits.length) {
                fresh.turn += 1;
                restart();
            }
        }
    }
    // is told of every message about colours, also when they are the same as before
    SystemPalette {
        onPaletteChanged: fresh.soon()
    }
    Connections {
        target: Look
        function onWishesChanged(): void {
            fresh.soon();
        }
    }
}
