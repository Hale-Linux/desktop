/*
    The row below the lists: settings, and what one does with the computer as a whole at the right end.
*/
import QtQuick
import org.halelinux.desktop as Hale
import org.kde.kcmutils as KCM
import org.kde.plasma.private.sessions as Sessions

Item {
    id: doors

    required property Cursor cursor
    signal leave

    implicitHeight: row.height
    // settings and the rest must not touch, whatever the typeface
    implicitWidth: row.width + 24 + ends.width

    Sessions.SessionManagement {
        id: session
    }

    component Way: Hale.Push {
        required property Cursor cursor
        readonly property bool markable: true
        solid: false
        pad: 8
        activeFocusOnTab: false
        marked: cursor.at === this
    }

    Row {
        id: row
        Way {
            cursor: doors.cursor
            drawing: "sliders"
            text: Hale.Words.settings
            onTriggered: {
                doors.leave();
                KCM.KCMLauncher.openSystemSettings("kcm_landingpage");
            }
        }
    }
    Row {
        id: ends
        anchors.right: parent.right
        Way {
            cursor: doors.cursor
            visible: session.canLock
            drawing: "lock"
            text: Hale.Words.lock
            onTriggered: {
                doors.leave();
                session.lock();
            }
        }
        Way {
            cursor: doors.cursor
            visible: session.canSuspend
            drawing: "moon"
            text: Hale.Words.sleep
            onTriggered: {
                doors.leave();
                session.suspend();
            }
        }
        Way {
            cursor: doors.cursor
            visible: session.canLogout
            drawing: "leave"
            text: Hale.Words.logOut
            onTriggered: {
                doors.leave();
                session.requestLogout();
            }
        }
        Way {
            cursor: doors.cursor
            visible: session.canReboot
            drawing: "restart"
            text: Hale.Words.restart
            onTriggered: {
                doors.leave();
                session.requestReboot();
            }
        }
        Way {
            cursor: doors.cursor
            visible: session.canShutdown
            drawing: "power"
            text: Hale.Words.shutDown
            onTriggered: {
                doors.leave();
                session.requestShutdown();
            }
        }
    }
}
