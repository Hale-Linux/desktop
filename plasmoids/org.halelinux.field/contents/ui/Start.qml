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
        spacing: 20

        Section {
            width: parent.width
            title: Hale.Words.pinned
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
            title: Hale.Words.often
            visible: used.count > 0
            Flow {
                width: parent.width
                Repeater {
                    id: used
                    model: start.library.often
                    delegate: Tile {
                        // two rows are enough: this is a reminder, not a second list of everything
                        visible: index < 6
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
            group: "Memo"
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
        Section {
            width: parent.width
            title: "Memo"
            visible: !Hale.Session.able
            Item {
                width: parent.width
                height: 40
                Hale.Copy {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - (way.visible ? way.width + 24 : 0)
                    elide: Text.ElideRight
                    text: !Hale.Session.present ? Hale.Words.absentShort
                        : !Hale.Session.configured ? Hale.Words.setUpShort
                        : Hale.Session.detail || Hale.Words.absentShort
                }
                Door {
                    id: way
                    cursor: start.cursor
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    visible: Hale.Session.present && !Hale.Session.configured
                    text: Hale.Words.setUp
                    onTriggered: start.setUp()
                }
            }
        }
    }
}
