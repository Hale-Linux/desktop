/*
    What somebody types on the empty desktop of this screen. Under our own sky the letters come one
    by one, see Hale.Typing. Under any other wallpaper, and from the shortcuts of Plasma's search
    window, cmd/hale-field announces the whole text each time and then activates the launcher.
*/
import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.workspace.dbus as DBus

Item {
    id: typed

    // a space alone opens nothing
    property bool open: false
    property string text: ""
    property int announced: 0
    signal letter(string text)
    signal whole(string text)

    // Whether this activation came with a text, and is thereby done.
    function claim(): bool {
        if (announced === 0) {
            return false;
        }
        announced -= 1;
        whole(text);
        return true;
    }

    visible: false

    Connections {
        target: Hale.Typing
        function onTyped(text: string, screen: string): void {
            if (!Hale.Typing.taken && screen === typed.Screen.name && (typed.open || text.trim() !== "")) {
                Hale.Typing.taken = true;
                typed.letter(text);
            }
        }
    }
    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: "org.kde.krunner"
        path: "/org/halelinux/Field"
        iface: "org.halelinux.Field1"

        function dbusTyped(text: string): void {
            typed.text = text;
            typed.announced += 1;
            forget.restart();
        }
    }
    // The activation went to the field on another screen.
    Timer {
        id: forget
        interval: 3000
        onTriggered: typed.announced = 0
    }
}
