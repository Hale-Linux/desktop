/*
    A sheet: the field, the stream, the calendar. It lies free beside the strip, as far from it as from
    the edge of the screen.

    It is a window of its own. In the middle it also covers the strip, because the field one types in
    stays in its place there.
*/
import QtQuick
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: sheet

    enum Stand { Left, Middle, Right }

    property int stand: Sheet.Stand.Middle
    // the screen the strip belongs to, in global coordinates
    property rect area
    // the strip itself, in the same coordinates; empty when nobody says so
    property rect bar
    property real paperWidth: 520
    property real paperHeight: 480
    property real rise: 0
    property bool wanted: false
    // On the screen, while the keyboard is still where it was, see Typing.qml.
    property bool quiet: false
    // The pointer moved since the sheet opened. One that only rests somewhere points at nothing.
    property bool aimed: false

    // moves with the paper
    default property alias content: body.data
    // stands still over the strip while the paper moves
    property alias foot: feet.data

    readonly property bool middle: stand === Sheet.Stand.Middle
    readonly property int shade: Math.max(0, Math.min(40, middle ? Math.floor((area.width - paperWidth) / 2) : 40))
    readonly property bool hangs: Look.above
    // how far the strip keeps from the edge of the screen
    readonly property real lift: bar.height <= 0 ? 0
        : Math.max(0, Math.min(64, Math.round(hangs ? bar.y - area.y : area.y + area.height - bar.y - bar.height)))
    readonly property int apart: Look.apart
    // the part of the window that lies over the strip
    readonly property int over: middle ? Look.stripHeight : 0
    // The most the paper can reach. The window always has this size: resized together with the paper
    // its foot would tremble, and the word of the compositor about an earlier size, which can come
    // late, would cut the paper off.
    readonly property real tallest: area.height - lift - Look.stripHeight - 2 * apart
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
        if (Look.still && !hangs) {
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
    readonly property rect span: bar.width > 0 && bar.width < area.width - 2 ? bar : Qt.rect(area.x + apart, 0, area.width - 2 * apart, 0)
    readonly property point place: Qt.point(Math.round(stand === Sheet.Stand.Left ? Math.max(area.x, span.x - apart)
            : stand === Sheet.Stand.Right ? Math.min(area.x + area.width, span.x + span.width + apart) - board.width
            : area.x + (area.width - board.width) / 2),
        Math.round(hangs ? area.y + lift + Look.stripHeight - over : area.y + area.height - lift - Look.stripHeight + over - board.height))

    x: place.x - Math.round(board.x)
    y: place.y - Math.round(board.y) + push
    // KWin moves a new window out of the room of a strip at the top, but not one that is there already.
    // So the place is said once more after the first frame, while nothing of the paper is seen yet.
    property int push: 0

    // Another window took the focus: it is in front already, so there is nothing to animate.
    onVisibleChanged: if (!visible && wanted) {
        wanted = false;
        climb.stop();
        rise = 0;
        closed();
    }
    // Start with the first frame on the screen, or half of the way would be over before it is seen.
    onFrameSwapped: if (wanted && rise < 1 && !climb.running) {
        if (hangs && rise === 0) {
            push = 1;
            Qt.callLater(() => push = 0);
        }
        climb.start();
    }
    onClosed: quiet = false
    Component.onCompleted: dress()

    mainItem: Item {
        id: board

        width: Math.round(sheet.paperWidth) + (sheet.middle ? 2 * sheet.shade : sheet.shade + sheet.apart)
        height: Math.round(sheet.tallest) + 2 * sheet.apart + sheet.over
        focus: true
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

            // it comes a little way out of the strip
            readonly property int slip: Math.round(14 * (1 - sheet.rise))

            x: sheet.stand === Sheet.Stand.Left ? sheet.apart : sheet.shade
            y: sheet.hangs ? sheet.over + sheet.apart - slip : board.height - sheet.over - sheet.apart - full + slip
            opacity: sheet.rise
            width: Math.round(sheet.paperWidth)
            height: full

            Behavior on full {
                enabled: !Look.still && sheet.rise === 1
                NumberAnimation { duration: Look.quick; easing.type: Easing.OutCubic }
            }

            SheetPaper {
                anchors.fill: parent
            }
            MouseArea {
                anchors.fill: parent
            }
            Item {
                id: body
                anchors.fill: parent
            }
        }
        Item {
            id: feet
            width: board.width
            y: sheet.hangs ? 0 : board.height - height
            height: sheet.over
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
