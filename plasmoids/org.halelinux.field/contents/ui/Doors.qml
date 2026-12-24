/*
    The row below the lists: settings, and what one does with the computer as a whole. As wide as the
    applications above it, so both stand in the same columns.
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
    readonly property real share: Math.floor(width / (1 + [session.canLock, session.canSuspend, session.canLogout, session.canReboot, session.canShutdown].filter(Boolean).length))

    component Way: Hale.Push {
        required property Cursor cursor
        readonly property bool markable: true
        stacked: true
        solid: false
        size: 13
        activeFocusOnTab: false
        marked: cursor.at === this
    }

    Sessions.SessionManagement {
        id: session
    }

    Row {
        id: row
        Way {
            cursor: doors.cursor
            width: doors.share
            drawing: "sliders"
            text: Hale.Words.settings
            onTriggered: {
                doors.leave();
                KCM.KCMLauncher.openSystemSettings("kcm_landingpage");
            }
        }
        Way {
            cursor: doors.cursor
            width: doors.share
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
            width: doors.share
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
            width: doors.share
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
            width: doors.share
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
            width: doors.share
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
