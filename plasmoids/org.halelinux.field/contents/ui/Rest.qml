/*
    The field while it is closed. Its width follows what stands on it, so the group stays compact
    in the middle of the screen.
*/
import QtQuick
import QtQuick.Layouts
import org.halelinux.desktop as Hale
import org.kde.taskmanager as TaskManager

Item {
    id: rest

    required property TaskManager.TasksModel tasks
    property real room: 0
    property bool wordless: false
    signal activated

    readonly property int inset: 48
    // as far as the mark of the keyboard goes
    readonly property real marked: inset + words.width
    readonly property bool telling: ["working", "waiting", "failed"].includes(Hale.Session.phase)
    readonly property real most: room > 0 ? room : 900
    readonly property real forWords: most - inset - 32 - apps.leastWidth - 8
    readonly property string hint: {
        const long = Hale.Session.present && Hale.Session.configured ? Hale.Words.hint : Hale.Words.hintAlone;
        return measure.advanceWidth(long) <= forWords ? long
            : measure.advanceWidth(Hale.Words.hintShort) <= forWords ? Hale.Words.hintShort : "";
    }

    Layout.minimumWidth: 200
    Layout.preferredWidth: Math.round(Math.min(most, Math.max(360, inset + words.implicitWidth + 40 + apps.width + 8)))
    Layout.preferredHeight: Hale.Look.stripHeight

    Behavior on Layout.preferredWidth {
        enabled: !Hale.Look.still && rest.Window.visibility !== Window.Hidden
        NumberAnimation { duration: Hale.Look.normal; easing.type: Easing.OutCubic }
    }

    Accessible.role: Accessible.Button
    Accessible.name: Hale.Words.field + ", " + (telling ? Hale.Session.word + ". " + Hale.Session.detail : hint)
    Accessible.onPressAction: rest.activated()
    activeFocusOnTab: true
    Keys.onReturnPressed: rest.activated()
    Keys.onSpacePressed: rest.activated()

    FontMetrics {
        id: measure
        font: guide.font
    }

    MouseArea {
        id: area
        anchors { fill: parent; rightMargin: apps.width + 8 }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rest.activated()
    }

    Hale.Horizon {
        id: line
        anchors { left: parent.left; leftMargin: ring.width / 2; right: parent.right }
        y: Hale.Look.lineY(rest.height, height)
    }
    Hale.Ring {
        id: ring
        y: Hale.Look.ringY(rest.height)
        phase: Hale.Session.phase
    }

    Row {
        id: words
        opacity: rest.wordless ? 0 : 1
        x: rest.inset
        y: Hale.Look.wordY(rest.height, guide.baselineOffset)
        spacing: 9

        Hale.Copy {
            visible: rest.telling
            onStrip: true
            weight: Font.Medium
            text: Hale.Session.word
        }
        Hale.Copy {
            id: guide
            onStrip: true
            readonly property string said: rest.telling ? Hale.Session.detail : rest.hint
            visible: said !== ""
            width: Math.min(implicitWidth, Math.max(0, rest.forWords - (rest.telling ? parent.children[0].width + 9 : 0)))
            elide: Text.ElideRight
            color: area.containsMouse ? Hale.Look.text2 : Hale.Look.text3
            text: said
        }
    }

    Apps {
        id: apps
        anchors { right: parent.right; rightMargin: 8 }
        y: Hale.Look.markY(rest.height, height)
        tasks: rest.tasks
        most: rest.most - rest.inset - 8
    }
}
