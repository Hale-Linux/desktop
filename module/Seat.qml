/*
    Seats a new window of the desktop where it was told to be. KWin moves a new one away from the
    strip, some time after its first frame, but not one that is there already. So the place is said
    again: once before anything of the paper is seen, and once when it has arrived.
*/
import QtQuick

Item {
    id: seat

    // a step to the side that the window adds to its place, taken back at once
    property int push: 0
    signal ready

    // with the first frame
    function begin(): void {
        if (!first.running) {
            push = 1;
            first.restart();
        }
    }
    function again(): void {
        push = 1;
        second.restart();
    }

    Timer {
        id: first
        interval: 40
        onTriggered: {
            seat.push = 0;
            seat.ready();
        }
    }
    Timer {
        id: second
        interval: 16
        onTriggered: seat.push = 0
    }
}
