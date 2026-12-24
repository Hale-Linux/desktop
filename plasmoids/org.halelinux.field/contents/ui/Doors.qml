/*
    The row below the lists: everywhere else one may want to go.
*/
import QtQuick
import org.halelinux.desktop as Hale
import org.kde.kcmutils as KCM
import org.kde.plasma.private.sessions as Sessions

Item {
    id: doors

    required property Cursor cursor
    // the list of all applications is open
    property bool inside: false
    signal turned
    signal leave

    implicitHeight: Math.max(30, Hale.Look.type(26))

    Sessions.SessionManagement {
        id: session
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 24
        Door {
            cursor: doors.cursor
            text: doors.inside ? Hale.Words.back : Hale.Words.allApps
            onTriggered: doors.turned()
        }
        Door {
            cursor: doors.cursor
            text: Hale.Words.settings
            onTriggered: {
                doors.leave();
                KCM.KCMLauncher.openSystemSettings("kcm_landingpage");
            }
        }
    }
    Row {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 24
        Door {
            cursor: doors.cursor
            visible: session.canLock
            text: Hale.Words.lock
            onTriggered: {
                doors.leave();
                session.lock();
            }
        }
        Door {
            cursor: doors.cursor
            visible: session.canSuspend
            text: Hale.Words.sleep
            onTriggered: {
                doors.leave();
                session.suspend();
            }
        }
        Door {
            cursor: doors.cursor
            visible: session.canLogout
            text: Hale.Words.logOut
            onTriggered: {
                doors.leave();
                session.requestLogout();
            }
        }
        Door {
            cursor: doors.cursor
            visible: session.canReboot
            text: Hale.Words.restart
            onTriggered: {
                doors.leave();
                session.requestReboot();
            }
        }
        Door {
            cursor: doors.cursor
            visible: session.canShutdown
            text: Hale.Words.shutDown
            onTriggered: {
                doors.leave();
                session.requestShutdown();
            }
        }
    }
}
