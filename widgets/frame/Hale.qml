/*
    What a widget has under the name `hale`: what it may know, and the few things it can ask for. The
    reference for assistants is widgets/guide.json.
*/
import QtQuick

QtObject {
    id: hale

    // the colours, fonts and distances of the design
    property var look: ({})
    // what widget.json asked for under "data"
    property var data: ({})
    // what the widget itself has kept
    property var kept: ({})
    // new every minute, or every second for a widget that shows them
    property date now: new Date()
    property bool seconds: false
    onDataChanged: {
        if (data.time && data.time.at !== minute) {
            minute = data.time.at;
            now = new Date();
        }
    }
    property real minute: 0
    readonly property Timer beat: Timer {
        running: hale.seconds
        repeat: true
        interval: 1000 - hale.now.getMilliseconds()
        onTriggered: hale.now = new Date()
    }
    property bool turkish: false
    property string hours: ""
    property var send: message => {}

    function size(points: real): int {
        return Math.round(points * hale.look.scale);
    }
    function words(tr: string, en: string): string {
        return hale.turkish ? tr : en;
    }
    // the time as the person has it on the strip
    function clock(date: date): string {
        return hale.hours === "24h" ? date.toLocaleTimeString(Qt.locale(), "HH:mm") : hale.hours === "12h" ? date.toLocaleTimeString(Qt.locale(), "h:mm AP")
            : date.toLocaleTimeString(Qt.locale(), Locale.ShortFormat);
    }
    function keep(name: string, value: var): void {
        const next = Object.assign({}, hale.kept);
        if (value === null || value === undefined) {
            delete next[name];
        } else {
            next[name] = value;
        }
        hale.kept = next;
        hale.send({ op: "keep", name: name, value: value ?? null });
    }
    function open(application: string): void {
        hale.send({ op: "open", name: application });
    }
    function ask(text: string): void {
        hale.send({ op: "ask", text: text });
    }
}
