/*
    Draws the widgets of a person, inside the sandbox of hale-widgets. Everything comes and goes as lines
    of JSON over the loopback; asking for the next line says that the last ones are done, which is how the
    program outside notices a widget that never ends.
*/
pragma ComponentBehavior: Bound

import QtQuick
import "Design.js" as Design

QtObject {
    id: root

    readonly property string door: "http://127.0.0.1:" + Application.arguments[Application.arguments.length - 1]
    property var design: Design.read("")
    property bool day: false
    property var hosts: ({})
    readonly property Component host: Host {}

    function say(message: var): void {
        const request = new XMLHttpRequest();
        request.open("POST", door + "/say");
        request.send(JSON.stringify(message));
    }

    function next(): void {
        const request = new XMLHttpRequest();
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE) {
                return;
            }
            if (request.status !== 200) {
                Qt.exit(1);
                return;
            }
            for (const line of request.responseText.split("\n")) {
                if (line) {
                    root.take(JSON.parse(line));
                }
            }
            root.next();
        };
        request.open("GET", door + "/next");
        request.send();
    }

    function take(message: var): void {
        if (message.look !== undefined) {
            design = Design.read(JSON.stringify(message.look));
        }
        if (message.mood !== undefined) {
            day = message.mood === "day";
        }
        if (message.widgets !== undefined) {
            arrange(message.widgets);
        }
        const one = hosts[message.to];
        if (one) {
            one.receive(message);
        }
    }

    // Who stays keeps running: only new sources are loaded again.
    function arrange(widgets: var): void {
        const next = {};
        for (const placed of widgets) {
            const old = hosts[placed.id];
            if (old && old.placed.layer === placed.layer && old.placed.stopped === placed.stopped) {
                old.placed = placed;
                next[placed.id] = old;
            } else {
                next[placed.id] = host.createObject(null, { placed: placed, frame: root });
            }
        }
        for (const id in hosts) {
            if (next[id] !== hosts[id]) {
                hosts[id].leave();
            }
        }
        hosts = next;
    }

    Component.onCompleted: {
        say({ op: "ready" });
        next();
    }
}
