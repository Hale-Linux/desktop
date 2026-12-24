/*
    Whom one talks to: the short list of assistants, and what follows from a choice, said before
    anything is sent. Memo is always the first of them.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Column {
    id: whom

    required property Chat chat
    property bool open: false
    signal done

    spacing: 6
    visible: open || consequence.visible
    onOpenChanged: if (open) {
        Qt.callLater(() => (rows.itemAt(Math.max(0, Hale.Session.assistants.findIndex(one => one.id === whom.chat.who.id))) as Item)?.forceActiveFocus(Qt.PopupFocusReason));
    }

    function step(from: int, by: int): void {
        (rows.itemAt((from + by + rows.count) % rows.count) as Item)?.forceActiveFocus(Qt.TabFocusReason);
    }

    Column {
        width: parent.width
        visible: whom.open
        Accessible.role: Accessible.List
        Accessible.name: Hale.Words.whom

        Rectangle {
            width: parent.width
            height: 1
            color: Hale.Look.hairline
        }
        Repeater {
            id: rows
            model: Hale.Session.assistants
            delegate: Item {
                id: row

                required property var modelData
                required property int index
                readonly property bool now: modelData.id === whom.chat.who.id
                readonly property bool ready: modelData.state === "ready"
                // something can be done about it
                readonly property bool able: ready || Hale.Helpers.preparable(modelData)
                readonly property bool warm: area.containsMouse || activeFocus || main.activeFocus || hover.hovered

                function take(): void {
                    if (ready) {
                        whom.chat.choose(modelData.id);
                    } else if (!able) {
                        whom.chat.trouble = Hale.Words.goneSentence(modelData.name);
                    } else {
                        Hale.Session.prepareAssistant(modelData.id, () => whom.chat.trouble = Hale.Words.notPassed);
                    }
                    whom.open = false;
                    whom.done();
                }

                width: whom.width
                height: Math.max(38, Hale.Look.type(36))
                activeFocusOnTab: true
                Accessible.role: Accessible.ListItem
                Accessible.name: name.text + (state_.text === "" ? "" : ", " + state_.text)
                Accessible.selected: now
                Accessible.onPressAction: row.take()
                Keys.onReturnPressed: row.take()
                Keys.onSpacePressed: row.take()
                Keys.onUpPressed: whom.step(index, -1)
                Keys.onDownPressed: whom.step(index, 1)

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.take()
                }
                Hale.Copy {
                    id: name
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width * 0.5)
                    elide: Text.ElideRight
                    size: 15
                    weight: row.now ? Font.Medium : Font.Normal
                    color: row.warm || row.now ? Hale.Look.text : row.ready ? Hale.Look.text2 : Hale.Look.text3
                    text: row.modelData.name
                    Accessible.ignored: true
                }
                Rectangle {
                    visible: row.now || row.activeFocus
                    anchors { left: name.left; right: name.right; bottom: parent.bottom; bottomMargin: 2 }
                    height: row.now ? Hale.Look.heavy : Hale.Look.line
                    color: Hale.Look.accent
                }
                Hale.Copy {
                    id: state_
                    visible: !main.visible
                    anchors { right: parent.right; baseline: name.baseline }
                    size: 13
                    color: row.warm && !row.ready && row.able ? Hale.Look.accentText : Hale.Look.text3
                    // whoever is made the main one here has read to which company the words go
                    text: !row.able ? Hale.Words.notThere : row.modelData.state === "sign-in" ? Hale.Words.signIn : row.modelData.state === "missing" ? Hale.Words.notInstalled
                        : [row.modelData.main ? Hale.Words.mainOne : "", Hale.Helpers.company(row.modelData.id)].filter(Boolean).join("  ·  ")
                    Accessible.ignored: true
                }
                Hale.TextAction {
                    id: main
                    visible: row.ready && !row.modelData.main && row.warm
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    size: 13
                    text: Hale.Words.makeMain
                    Accessible.name: text + ": " + row.modelData.name
                    onTriggered: Hale.Session.setAssistant(row.modelData.id, () => whom.chat.trouble = Hale.Words.notPassed)
                    HoverHandler {
                        id: hover
                    }
                }
            }
        }
    }
    Hale.Copy {
        id: consequence
        width: parent.width
        visible: text !== ""
        wrapMode: Text.Wrap
        size: 13
        color: Hale.Look.text3
        text: whom.open ? (whom.chat.blank ? "" : Hale.Words.otherBeginsNew)
            : [whom.chat.turned && whom.chat.blank ? Hale.Words.newWith(whom.chat.who.name) : "", whom.chat.notice].filter(Boolean).join(" ")
    }
}
