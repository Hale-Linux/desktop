/*
    One thing Memo did for an answer, or is doing.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: line

    required property var step
    readonly property bool now: step.state === "working"
    readonly property bool broken: step.state === "failed"

    height: Math.max(ring.height, words.height)
    Accessible.role: Accessible.ListItem
    Accessible.name: name.text + ". " + found.text

    Hale.Ring {
        id: ring
        size: 18
        stroke: 1.5
        y: Math.max(0, (name.height - height) / 2)
        opacity: line.now || line.broken ? 1 : 0.45
        phase: line.now ? "working" : line.broken ? "failed" : "idle"
        color: line.broken ? Hale.Look.red : Hale.Look.ring
    }
    Column {
        id: words
        anchors { left: ring.right; leftMargin: 12; right: parent.right }
        Hale.Copy {
            id: name
            width: parent.width
            wrapMode: Text.Wrap
            size: 15
            weight: line.now ? Font.Medium : Font.Normal
            color: line.now ? Hale.Look.text : Hale.Look.text2
            text: String(line.step.name ?? "")
            Accessible.ignored: true
        }
        Hale.Copy {
            id: found
            width: parent.width
            visible: text !== ""
            wrapMode: Text.Wrap
            maximumLineCount: 4
            elide: Text.ElideRight
            size: 14
            color: Hale.Look.text3
            text: String(line.step.found ?? "")
            Accessible.ignored: true
        }
    }
}
