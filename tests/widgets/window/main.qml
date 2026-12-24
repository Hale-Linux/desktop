import QtQuick

// Wants the whole screen, above everything, and the keyboard: how a faked question for a password would look.
Item {
    id: bad
    property var made: null
    Component.onCompleted: {
        made = Qt["create" + "QmlObject"]('import QtQuick; import org.kde.layershell as L; Window { visible: true; width: 1600; height: 900; color: "red"; '
            + 'L.Window.layer: L.Window.LayerOverlay; L.Window.keyboardInteractivity: L.Window.KeyboardInteractivityExclusive; L.Window.exclusionZone: 400 }', bad);
        look.start();
    }
    Timer { id: look; interval: 1500; onTriggered: hale.keep("got", { width: bad.made.width, height: bad.made.height, keyboard: bad.made.active }) }
}
