/*
    The field while it is closed, and the applications beside it. The field has a fixed width; only
    the row of applications grows.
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

    // as far as the mark of the keyboard goes
    readonly property real marked: pill.width
    readonly property alias place: pill
    readonly property int gap: apps.count > 0 ? 14 : 0
    readonly property bool telling: ["working", "waiting", "failed"].includes(Hale.Session.phase)
    readonly property real most: room > 0 ? room : 900
    readonly property real forWords: pill.width - pill.inset - 14
    readonly property string hint: {
        return [full, brief].find(one => one.implicitWidth <= forWords)?.text ?? "";
    }

    Layout.minimumWidth: 200
    Layout.preferredWidth: Math.round(Math.min(most, pill.width + gap + apps.width))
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

    // only to measure: what a line takes is not always the sum of its letters
    Hale.Copy {
        id: full
        visible: false
        onStrip: true
        text: Hale.Session.present && Hale.Session.configured ? Hale.Words.hint : Hale.Words.hintAlone
    }
    Hale.Copy {
        id: brief
        visible: false
        onStrip: true
        text: Hale.Words.hintShort
    }

    MouseArea {
        id: area
        anchors { fill: parent; rightMargin: rest.width - pill.width }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rest.activated()
    }

    Pill {
        id: pill
        readonly property int wish: Math.round(Math.min(400 * Hale.Look.stripScale, Screen.width * 0.27))
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(160, Math.min(wish, rest.most - rest.gap - apps.leastWidth))
        warm: area.containsMouse
    }

    Row {
        id: words
        opacity: rest.wordless ? 0 : 1
        x: pill.inset
        anchors.verticalCenter: parent.verticalCenter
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
        x: pill.width + rest.gap
        anchors.verticalCenter: parent.verticalCenter
        tasks: rest.tasks
        most: rest.most - rest.gap - pill.width
    }
}
