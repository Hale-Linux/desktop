/*
    A sheet that rises from the line: the command field, the stream, the calendar.

    It is a window of its own. In the middle it reaches down to the line; at a corner it ends where
    the strip begins and the strip draws the rest of the paper behind its own things, so they stay
    usable while the sheet is open (see Papers.qml in the strip).
*/
import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: sheet

    enum Stand { Left, Middle, Right }

    property int stand: Sheet.Stand.Middle
    // the screen the strip belongs to, in global coordinates
    property rect area
    property real paperWidth: 520
    // from the line up
    property real paperHeight: 480
    property real rise: 0
    property bool wanted: false

    // rises and sinks with the paper; its lower edge is the lower edge of the window
    default property alias content: body.data
    // stands still on the line while the paper moves
    property alias foot: feet.data

    readonly property bool middle: stand === Sheet.Stand.Middle
    readonly property int shade: 40
    // what the strip draws of the paper
    readonly property int stripPart: middle ? 0 : Look.stripHeight - Look.below
    readonly property real tallest: area.height - Look.below - shade

    signal opened
    signal closed

    function open(): void {
        if (wanted) {
            return;
        }
        wanted = true;
        sink.stop();
        visible = true;
        raise();
        requestActivate();
        opened();
        if (Look.still) {
            rise = 1;
        }
    }

    function close(): void {
        if (!wanted) {
            return;
        }
        wanted = false;
        climb.stop();
        if (Look.still || !visible) {
            settle();
        } else {
            sink.start();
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
        closed();
    }

    type: PlasmaCore.Dialog.AppletPopup
    location: PlasmaCore.Types.Floating
    backgroundHints: PlasmaCore.Dialog.NoBackground
    flags: Qt.FramelessWindowHint
    hideOnWindowDeactivate: true
    color: "transparent"
    visible: false

    x: Math.round(stand === Sheet.Stand.Left ? area.x
        : stand === Sheet.Stand.Right ? area.x + area.width - board.width
        : area.x + (area.width - board.width) / 2)
    y: Math.round(area.y + area.height - Look.below - stripPart - board.height)

    // Another window took the focus: it is in front already, so there is nothing to animate.
    onVisibleChanged: if (!visible && wanted) {
        wanted = false;
        climb.stop();
        rise = 0;
        closed();
    }
    // Start with the first frame on the screen, or half of the way would be over before it is seen.
    onFrameSwapped: if (wanted && rise < 1 && !climb.running) {
        climb.start();
    }

    mainItem: Item {
        id: board

        width: Math.round(sheet.paperWidth) + (sheet.middle ? 2 * sheet.shade : sheet.shade)
        height: Math.round(Math.min(sheet.paperHeight, sheet.tallest)) - sheet.stripPart + sheet.shade

        // Beside the paper is outside.
        MouseArea {
            anchors.fill: parent
            onPressed: sheet.close()
        }

        Item {
            id: paper

            readonly property real full: board.height - sheet.shade + sheet.stripPart

            x: sheet.stand === Sheet.Stand.Left ? 0 : sheet.shade
            y: board.height + sheet.stripPart - Math.round(full * sheet.rise)
            width: Math.round(sheet.paperWidth)
            height: full

            SheetPaper {
                anchors.fill: parent
                leftEdge: sheet.stand !== Sheet.Stand.Left
                rightEdge: sheet.stand !== Sheet.Stand.Right
            }
            MouseArea {
                anchors.fill: parent
            }
            Item {
                id: body
                width: parent.width
                height: parent.height - sheet.stripPart
            }
        }
        Item {
            id: feet
            x: paper.x
            width: paper.width
            anchors.bottom: parent.bottom
            height: Look.stripHeight - Look.below
        }
    }

    readonly property NumberAnimation climbing: NumberAnimation {
        id: climb
        target: sheet
        property: "rise"
        to: 1
        duration: Look.normal
        easing.type: Easing.OutCubic
    }
    readonly property SequentialAnimation sinking: SequentialAnimation {
        id: sink
        NumberAnimation {
            target: sheet
            property: "rise"
            to: 0
            duration: Look.quick
            easing.type: Easing.InCubic
        }
        ScriptAction { script: sheet.settle() }
    }
}
