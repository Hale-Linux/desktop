import QtQuick

Item {
    Text { text: "loop" }
    Timer { interval: 800; running: true; onTriggered: { while (true) {} } }
}
