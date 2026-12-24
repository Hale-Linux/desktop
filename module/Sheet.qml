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
    // The most the paper will reach while it is open. The window gets this size once: resizing it
    // together with the paper would make its foot tremble.
    property real reach: paperHeight
    property real rise: 0
    property bool wanted: false
    // On the screen, while the keyboard is still where it was, see Typing.qml.
    property bool quiet: false
    // The pointer moved since the sheet opened. One that only rests somewhere points at nothing.
    property bool aimed: false

    // rises and sinks with the paper; its lower edge is the lower edge of the window
    default property alias content: body.data
    // stands still on the line while the paper moves
    property alias foot: feet.data

    readonly property bool middle: stand === Sheet.Stand.Middle
    readonly property int shade: Math.max(0, Math.min(40, middle ? Math.floor((area.width - paperWidth) / 2) : 40))
    // what the strip draws of the paper
    readonly property int stripPart: middle ? 0 : Look.stripHeight - Look.below
    // The two parts overlap, or a gap would show between them at a scale like 125 %.
    readonly property int seam: middle ? 0 : 1
    readonly property real tallest: area.height - Look.below - shade

    // the height it has now, on its way to paperHeight
    readonly property real standing: Math.min(paperHeight, tallest)

    signal opened
    signal closed
    // Keys nobody inside wanted. Escape closes the sheet unless a handler accepts it.
    signal keyPressed(var event)

    function open(): void {
        if (wanted) {
            return;
        }
        wanted = true;
        aimed = false;
        sink.stop();
        if (!visible) {
            dress();
        }
        visible = true;
        if (!quiet) {
            raise();
            requestActivate();
        }
        opened();
        if (Look.still) {
            rise = 1;
        }
    }

    function openQuietly(): void {
        quiet = quiet || !wanted && !visible;
        open();
    }

    function takeKeyboard(): void {
        if (quiet) {
            quiet = false;
            dress();
        }
    }

    // KWin gives the keyboard to every new window of the shell except to a notification that does not
    // want it, and to that one as soon as it does. The type has to be the last to change.
    function dress(): void {
        flags = Qt.FramelessWindowHint | (quiet ? Qt.WindowDoesNotAcceptFocus : 0);
        type = quiet ? PlasmaCore.Dialog.Notification : PlasmaCore.Dialog.AppletPopup;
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

    location: PlasmaCore.Types.Floating
    backgroundHints: PlasmaCore.Dialog.NoBackground
    hideOnWindowDeactivate: true
    color: "transparent"
    visible: false

    // Where the board has to stand on the screen. The window can be larger: Plasma keeps the margins
    // of backgrounds in a memory that all popups without one share, and the first of them that gets a
    // background leaves its margins there for the others.
    readonly property point place: Qt.point(Math.round(stand === Sheet.Stand.Left ? area.x
            : stand === Sheet.Stand.Right ? area.x + area.width - board.width
            : area.x + (area.width - board.width) / 2),
        Math.round(area.y + area.height - Look.below - stripPart + seam - board.height))

    x: place.x - Math.round(board.x)
    y: place.y - Math.round(board.y)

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
    onClosed: quiet = false
    Component.onCompleted: dress()

    mainItem: Item {
        id: board

        width: Math.round(sheet.paperWidth) + (sheet.middle ? 2 * sheet.shade : sheet.shade)
        height: Math.round(Math.min(Math.max(sheet.reach, sheet.paperHeight), sheet.tallest)) - sheet.stripPart + sheet.seam + sheet.shade
        focus: true
        // the paper goes on below, where the strip draws it
        clip: true
        Keys.onPressed: event => {
            event.accepted = false;
            sheet.keyPressed(event);
            if (!event.accepted && event.key === Qt.Key_Escape) {
                event.accepted = true;
                sheet.close();
            }
        }

        // Beside the paper is outside.
        MouseArea {
            anchors.fill: parent
            onPressed: sheet.close()
        }

        Item {
            id: paper

            property real full: Math.round(sheet.standing)

            x: sheet.stand === Sheet.Stand.Left ? 0 : sheet.shade
            y: board.height + sheet.stripPart - sheet.seam - Math.round(full * sheet.rise)
            width: Math.round(sheet.paperWidth)
            height: full

            Behavior on full {
                enabled: !Look.still && sheet.rise === 1
                NumberAnimation { duration: Look.quick; easing.type: Easing.OutCubic }
            }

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
        // keeps the pointer from what is below until then; clicks go through
        Item {
            anchors.fill: parent
            visible: !sheet.aimed
            HoverHandler {
                property point first
                blocking: true
                onHoveredChanged: first = point.scenePosition
                onPointChanged: if (hovered && Math.abs(point.scenePosition.x - first.x) + Math.abs(point.scenePosition.y - first.y) > 4) {
                    sheet.aimed = true;
                }
            }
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
