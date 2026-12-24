import QtQuick

Item {
    property var all: []
    Timer { interval: 50; repeat: true; running: true; onTriggered: parent.all.push(new Uint8Array(8 << 20).fill(1)) }
}
