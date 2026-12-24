/*
    What Memo did so far, one line each: the thing it did, and what it found. The ring stands
    beside the one that is going on.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Column {
    id: steps

    property var list: []
    // shown while there is no step yet
    property bool thinking: false
    property bool stoppable: false
    required property Cursor cursor
    signal stopped

    readonly property var rows: thinking ? list.concat({ name: Hale.Words.thinking, found: "", state: "working" }) : list
    readonly property int last: rows.length - 1
    // What a step is called stands on one line as long as the other column keeps its half.
    readonly property int column: Math.max(164, Math.min(Math.ceil(longest.implicitWidth), Math.floor(width / 2)))

    spacing: 13

    Hale.Copy {
        id: longest
        visible: false
        weight: Font.Medium
        text: steps.rows.map(step => String(step.name ?? "")).join("\n")
    }
    Repeater {
        // Counting instead of handing over the list keeps the rows, and with them the turning ring,
        // when only the words in them change.
        model: steps.rows.length
        delegate: Item {
            id: line

            required property int index
            readonly property var step: steps.rows[index] ?? {}
            readonly property bool now: step.state === "working"
            readonly property bool broken: step.state === "failed"

            width: steps.width
            height: Math.max(name.height, found.height)
            Accessible.role: Accessible.ListItem
            Accessible.name: name.text + ". " + found.text

            Hale.Ring {
                visible: line.now || line.broken
                x: -44
                anchors { verticalCenter: name.verticalCenter }
                size: 20
                stroke: 1.6
                phase: line.broken ? "failed" : "working"
                color: line.broken ? Hale.Look.red : Hale.Look.ring
            }
            Hale.Copy {
                id: name
                objectName: "name"
                width: steps.column
                wrapMode: Text.Wrap
                weight: line.now ? Font.Medium : Font.Normal
                color: line.now ? Hale.Look.text : Hale.Look.text3
                text: String(line.step.name ?? "")
            }
            Hale.Copy {
                id: found
                anchors { left: parent.left; leftMargin: steps.column + 12; right: parent.right; rightMargin: stop.visible ? stop.width + 24 : 0 }
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                text: String(line.step.found ?? "")
            }
            Door {
                id: stop
                cursor: steps.cursor
                visible: steps.stoppable && line.index === steps.last
                anchors { right: parent.right; baseline: name.baseline }
                size: 16
                text: Hale.Words.stop
                onTriggered: steps.stopped()
            }
        }
    }
}
