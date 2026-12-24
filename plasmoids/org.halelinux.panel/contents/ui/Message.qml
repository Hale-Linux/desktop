/*
    One thing that was said: by the person on a raised ground, by Memo as plain text, with what it did
    for it and what it wants to know.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: message_

    required property var message
    required property Chat chat
    property bool newest: false

    readonly property bool mine: message.from === "you"
    readonly property bool running: message.state === "working" || message.state === "waiting"
    readonly property bool broken: message.state === "failed" || message.state === "cancelled"
    readonly property var steps: message.steps ?? []
    readonly property var pending: message.pending ?? null
    readonly property string words: String(message.text ?? "")
    // finished steps are told in one line until somebody wants to see them
    property bool unfolded: false

    height: body.height
    Accessible.role: Accessible.ListItem
    Accessible.name: (mine ? Hale.Words.you : "Memo") + ": " + (mine ? words : Hale.Marks.plain(words))

    HoverHandler {
        id: over
    }

    Rectangle {
        visible: message_.mine
        anchors { fill: parent; leftMargin: -14; rightMargin: -14; topMargin: -10; bottomMargin: -10 }
        radius: Hale.Look.radius
        color: Hale.Look.panel
        border { width: 1; color: Hale.Look.hairline }
    }

    Column {
        id: body
        width: parent.width
        spacing: 12

        Flow {
            width: parent.width
            spacing: 8
            visible: shown.count > 0
            Repeater {
                id: shown
                model: message_.message.pictures ?? []
                delegate: Preview {
                    required property string modelData
                    path: modelData
                    size: 96
                }
            }
        }
        Hale.Copy {
            width: parent.width
            visible: message_.mine && text !== ""
            wrapMode: Text.Wrap
            size: 15
            color: Hale.Look.text
            text: message_.words
            Accessible.ignored: true
        }

        Hale.TextAction {
            visible: !message_.mine && !message_.running && message_.steps.length > 0
            size: 14
            ink: Hale.Look.text3
            text: message_.unfolded ? Hale.Words.fewer : Hale.Words.didSteps(message_.steps.length)
            onTriggered: message_.unfolded = !message_.unfolded
        }
        Repeater {
            model: message_.running || message_.unfolded ? message_.steps.length : 0
            delegate: Step {
                required property int index
                width: body.width
                step: message_.steps[index] ?? {}
            }
        }
        Step {
            width: body.width
            visible: message_.running && !message_.pending && message_.words === "" && !message_.steps.some(step => step.state === "working")
            step: ({ name: Hale.Words.thinking, found: "", state: "working" })
        }

        Hale.Markdown {
            width: parent.width
            visible: !message_.mine && source !== ""
            size: 15
            source: message_.mine ? "" : message_.words
        }
        Hale.Copy {
            visible: message_.broken && message_.words === ""
            text: Hale.Words.outcome(String(message_.message.state ?? ""))
        }

        Question {
            width: parent.width
            visible: message_.pending !== null
            pending: message_.pending ?? {}
        }

        Row {
            id: after
            visible: !message_.mine && (message_.running && message_.pending === null || !message_.running)
            spacing: 22
            // quiet until somebody wants it; the last answer always offers it
            opacity: message_.newest || over.hovered || again.activeFocus || copy.activeFocus ? 1 : 0
            Hale.TextAction {
                visible: message_.running && String(message_.message.id ?? "") !== ""
                size: 14
                text: Hale.Words.stop
                onTriggered: Hale.Session.cancel(String(message_.message.id))
            }
            Hale.TextAction {
                id: copy
                property bool done: false
                visible: !message_.running && message_.words !== ""
                size: 14
                ink: Hale.Look.text3
                text: done ? Hale.Words.copied : Hale.Words.copy
                onTriggered: {
                    clip.put(message_.words);
                    done = true;
                    undo.restart();
                }
                Timer {
                    id: undo
                    interval: 1600
                    onTriggered: copy.done = false
                }
            }
            Hale.TextAction {
                id: again
                visible: message_.broken && message_.newest && !message_.chat.busy
                size: 14
                text: Hale.Words.retry
                onTriggered: message_.chat.ask(String(message_.chat.current.ask ?? ""), message_.chat.album)
            }
        }
    }
    Clip {
        id: clip
    }
}
