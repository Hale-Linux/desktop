/*
    Seats a new window of the desktop where it was told to be. KWin moves a new one away from the
    strip when it first shows it, and how long after its first frame that is depends on how busy the
    computer is. A window cannot ask where it is. So the place is said again several times: once
    before anything of the paper is seen, and then until even a slow computer has shown it.
*/
import QtQuick

Item {
    id: seat

    // a step to the side that the window adds to its place, taken back at once
    property int push: 0
    // how long after the one before the place is said once more
    readonly property list<int> waits: [40, 120, 200, 400, 1000]
    property int round: 0
    property bool waiting: false
    signal ready

    // with the first frame
    function begin(): void {
        if (!waiting) {
            waiting = true;
            round = 0;
            again.stop();
            say();
        }
    }
    // A window that gets another size is moved away as well.
    function anew(): void {
        if (!waiting) {
            round = 0;
            again.stop();
            say();
        }
    }
    function say(): void {
        push = 1;
        back.restart();
    }

    Timer {
        id: back
        // more than a frame, or KWin may see only one of the two places
        interval: 50
        onTriggered: {
            seat.push = 0;
            if (seat.round < seat.waits.length) {
                again.interval = seat.waits[seat.round];
                again.start();
            }
        }
    }
    Timer {
        id: again
        onTriggered: {
            seat.round += 1;
            seat.say();
            if (seat.waiting) {
                seat.waiting = false;
                seat.ready();
            }
        }
    }
}
