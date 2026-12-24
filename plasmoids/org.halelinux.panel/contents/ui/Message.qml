/*
    One thing that was said, in a bubble: that of the person on the right in the tint of the accent, that
    of Memo on the left, with what it did for it and what it wants to know.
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

    signal elsewhere
    readonly property real most: width * (mine ? 0.86 : 0.94)

    height: body.height + 24
    Accessible.role: Accessible.ListItem
    Accessible.name: (mine ? Hale.Words.you : chat.who.name) + ": " + (mine ? words : Hale.Marks.plain(words))

    HoverHandler {
        id: over
    }

    Rectangle {
        id: bubble
        x: message_.mine ? message_.width - width : 0
        // a short question gets a small bubble
        width: message_.mine && shown.count === 0 ? Math.min(message_.most, Math.ceil(ruler.implicitWidth) + 30) : message_.most
        height: parent.height
        radius: Hale.Look.round
        color: message_.mine ? Hale.Look.over(Hale.Look.sheet, Hale.Look.selection) : Hale.Look.over(Hale.Look.sheet, Hale.Look.faint(Hale.Look.text, 0.05))
    }

    // How long the question is without a break. The line itself cannot tell: it is as wide as the bubble.
    Hale.Copy {
        id: ruler
        visible: false
        size: line.size
        text: message_.mine ? message_.words : ""
        Accessible.ignored: true
    }

    Column {
        id: body
        x: bubble.x + 14
        y: 12
        width: bubble.width - 28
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
            id: line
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
            // quieter below older answers
            opacity: message_.newest || over.hovered || again.activeFocus || copy.activeFocus ? 1 : 0.6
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
                    board.put(message_.words);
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
                visible: message_.newest && !message_.running && message_.chat.at !== ""
                size: 14
                ink: Hale.Look.text3
                text: Hale.Words.inMemo
                onTriggered: message_.elsewhere()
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
        id: board
    }
}
