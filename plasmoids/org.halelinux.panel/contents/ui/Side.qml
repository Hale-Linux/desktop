/*
    The paper of the side panel: it slides in from the left edge and lies free beside the strip like
    the other sheets. Unlike them it stays while one works in another window, because one drags
    pictures into it and reads in it. It goes when it sends somebody to another window itself.
*/
import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: panel

    property rect area
    property rect bar
    property bool wanted: false
    // the assistants of which it was said where the words go
    property alias told: talk.told
    property real rise: 0

    // what the strip asks a sheet
    readonly property int stand: Hale.Sheet.Stand.Left
    readonly property real paperWidth: Math.round(Math.max(Math.min(Hale.Look.type(380), area.width - 48), Math.min(Hale.Look.type(600), area.width * 0.26)))
    readonly property real lift: bar.height <= 0 ? 0
        : Math.max(0, Math.min(64, Math.round(Hale.Look.above ? bar.y - area.y : area.y + area.height - bar.y - bar.height)))
    readonly property int apart: Hale.Look.apart
    readonly property real room: Hale.Look.stripHeight + lift
    readonly property int shade: 32

    function open(): void {
        if (wanted) {
            return;
        }
        wanted = true;
        away.stop();
        visible = true;
        raise();
        requestActivate();
        talk.begin();
    }
    function close(): void {
        if (!wanted) {
            return;
        }
        wanted = false;
        come.stop();
        talk.end();
        if (Hale.Look.still || !visible) {
            settle();
        } else {
            away.start();
        }
    }
    function toggle(): void {
        if (wanted) {
            close();
        } else {
            open();
        }
    }
    function settle(): void {
        rise = 0;
        visible = false;
    }

    location: PlasmaCore.Types.Floating
    backgroundHints: PlasmaCore.Dialog.NoBackground
    type: PlasmaCore.Dialog.AppletPopup
    flags: Qt.FramelessWindowHint
    hideOnWindowDeactivate: false
    title: Hale.Words.talk
    color: "transparent"
    visible: false
    x: area.x - Math.round(board.x)
    y: area.y + (Hale.Look.above ? room : 0) - Math.round(board.y) + seat.push

    onVisibleChanged: if (!visible && wanted) {
        wanted = false;
        come.stop();
        rise = 0;
        talk.end();
    }
    onWidthChanged: if (visible) {
        seat.anew();
    }
    onHeightChanged: if (visible) {
        seat.anew();
    }
    onFrameSwapped: if (wanted && rise < 1 && !come.running) {
        seat.begin();
    }

    mainItem: FocusScope {
        id: board

        width: panel.apart + panel.paperWidth + panel.shade
        height: Math.round(panel.area.height - panel.room)
        focus: true
        clip: true
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Escape) {
                if (!talk.back()) {
                    panel.close();
                }
            } else if (event.modifiers === Qt.ControlModifier && event.key === Qt.Key_N) {
                talk.fresh();
            } else if (event.modifiers & Qt.ControlModifier && (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)) {
                talk.step(event.key === Qt.Key_Backtab || event.modifiers & Qt.ShiftModifier ? -1 : 1);
            } else {
                event.accepted = false;
            }
        }

        Hale.Seat {
            id: seat
            onReady: if (panel.wanted) {
                come.start();
            }
        }
        Item {
            id: sheet
            x: panel.apart - Math.round((1 - panel.rise) * board.width)
            y: panel.apart
            width: panel.paperWidth
            height: parent.height - 2 * panel.apart

            Hale.SheetPaper {
                anchors.fill: parent
            }
            Talk {
                id: talk
                anchors.fill: parent
                onLeave: panel.close()
            }
        }
    }

    readonly property NumberAnimation coming: NumberAnimation {
        id: come
        target: panel
        property: "rise"
        to: 1
        duration: Hale.Look.normal
        easing.type: Easing.OutCubic
    }
    readonly property SequentialAnimation going: SequentialAnimation {
        id: away
        NumberAnimation {
            target: panel
            property: "rise"
            to: 0
            duration: Hale.Look.quick
            easing.type: Easing.InCubic
        }
        ScriptAction { script: panel.settle() }
    }
}
