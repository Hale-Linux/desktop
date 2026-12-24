/*
    Whether a graphics card draws the screen. Without one, as in most virtual machines, every
    picture is work for the processor: large things stand still then, and small ones take fewer
    steps.
*/
pragma Singleton

import QtQuick
import org.kde.plasma.workspace.dbus as DBus
import "Format.js" as Format

Item {
    id: machine

    property bool slow: false
    // the window manager has answered, or cannot
    property bool known: false
    property bool asked: false

    // For whatever is about to move. Nothing is asked before.
    function look(): void {
        if (asked) {
            return;
        }
        asked = true;
        DBus.SessionBus.asyncCall({
            service: "org.kde.KWin",
            path: "/KWin",
            iface: "org.kde.KWin",
            member: "supportInformation"
        }, reply => {
            slow = Format.drawnByProcessor(reply.value?.value ?? reply.value);
            known = true;
        }, () => known = true);
    }
}
