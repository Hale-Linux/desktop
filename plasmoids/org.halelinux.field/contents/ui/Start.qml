/*
    The first thing the sheet shows: what is pinned and what is used often.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Hale.Rolls {
    id: start

    required property Library library
    required property Cursor cursor
    signal opened
    signal asked
    signal setUp

    Column {
        width: start.width
        spacing: 14

        Section {
            width: parent.width
            title: ""
            visible: start.library.pinned.count > 0
            Flow {
                width: parent.width
                Repeater {
                    model: start.library.pinned
                    delegate: Tile {
                        source: start.library.pinned
                        library: start.library
                        cursor: start.cursor
                        onOpened: start.opened()
                    }
                }
            }
        }
        Section {
            width: parent.width
            // the head of the sheet names it when it is the only one
            title: start.library.pinned.count > 0 ? Hale.Words.often : ""
            visible: used.count > 0
            Flow {
                width: parent.width
                Repeater {
                    id: used
                    model: start.library.often
                    delegate: Tile {
                        // one row is enough: this is a reminder, not a second list of everything
                        visible: index < across
                        source: start.library.often
                        library: start.library
                        cursor: start.cursor
                        onOpened: start.opened()
                    }
                }
            }
        }
        // what Memo is doing, or did last
        Find {
            id: last
            readonly property bool markable: true
            readonly property var request: Hale.Session.current

            width: parent.width
            visible: Hale.Session.able && title !== ""
            title: String(request.ask ?? "").replace(/\s+/g, " ")
            detail: Hale.Session.busy ? Hale.Session.word : Hale.Words.outcome(String(request.state ?? ""))
            verb: Hale.Words.show
            marked: start.cursor.at === this
            onTriggered: start.asked()

            Hale.Ring {
                anchors.centerIn: parent
                size: 20
                stroke: 1.6
                phase: Hale.Session.busy ? Hale.Session.phase : last.request.state === "failed" ? "failed" : "idle"
                color: last.warm ? Hale.Look.ring : Hale.Look.text2
            }
        }
        Rectangle {
            width: parent.width
            height: Math.max(56, told.height + 20)
            visible: !Hale.Session.able
            radius: Hale.Look.soft
            color: Hale.Look.faint(Hale.Look.text, 0.05)
            Hale.Ring {
                id: sign
                x: 16
                anchors.verticalCenter: parent.verticalCenter
                size: 22
                stroke: 1.75
                phase: "off"
            }
            Hale.Copy {
                id: told
                anchors { left: sign.right; leftMargin: 14; right: way.visible ? way.left : parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                size: 15
                text: "Memo: " + (!Hale.Session.present ? Hale.Words.absentShort
                    : !Hale.Session.configured ? Hale.Words.setUpShort
                    : Hale.Session.detail || Hale.Words.absentShort)
            }
            Hale.Push {
                id: way
                readonly property bool markable: true
                activeFocusOnTab: false
                marked: start.cursor.at === this
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                visible: Hale.Session.present && !Hale.Session.configured
                text: Hale.Words.setUp
                onTriggered: start.setUp()
            }
        }
    }
}
