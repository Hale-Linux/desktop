/*
    The line one writes on: the same ring, line and words as in the field, but it can hold several
    lines and pictures. Enter sends, Shift+Enter begins a new line.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: write

    required property Chat chat
    property real most: 260
    property alias text: input.text
    readonly property alias album: gallery
    // the list of assistants lies above the line
    property alias choosing: whom.open
    readonly property string trouble: gallery.trouble || chat.trouble
    readonly property bool elsewhere: Hale.Session.busy && !chat.runs && chat.sent === null

    implicitHeight: column.height + 18
    height: implicitHeight

    function take(): void {
        input.forceActiveFocus(Qt.ActiveWindowFocusReason);
    }
    function insert(text: string): void {
        input.insert(input.cursorPosition, text);
    }
    function say(text: string): void {
        input.Accessible.announce(text);
    }
    // a question that did not get through is not lost, nor is what was written since
    function giveBack(text: string, pictures: var): void {
        if (input.text === "") {
            input.text = text;
            input.cursorPosition = text.length;
        }
        if (gallery.paths.length === 0) {
            gallery.paths = pictures;
        }
    }
    // Enter came while a pasted picture was still on its way
    property bool eager: false
    function send(): void {
        eager = gallery.pending;
        if (eager) {
            return;
        }
        const words = input.text.trim(), pictures = gallery.paths;
        if (words === "" && pictures.length === 0) {
            return;
        }
        input.clear();
        gallery.clear();
        chat.ask(words, pictures);
    }

    Album {
        id: gallery
        onAdded: write.take()
        onPendingChanged: if (!pending && write.eager) {
            write.send();
        }
        onWished: text => {
            if (input.text === "") {
                input.text = text;
                input.cursorPosition = text.length;
            }
        }
    }
    Clip {
        id: board
    }

    Column {
        id: column
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        spacing: 10

        Hale.Copy {
            x: 8
            width: parent.width - 8
            visible: text !== ""
            size: 14
            wrapMode: Text.Wrap
            color: write.trouble !== "" ? Hale.Look.red : Hale.Look.text3
            text: write.trouble || (write.elsewhere ? Hale.Words.memoBusy : "")
            onTextChanged: if (text !== "") {
                write.say(text);
            }
        }
        Flow {
            x: 8
            width: parent.width - 8
            spacing: 8
            visible: gallery.paths.length > 0
            Repeater {
                model: gallery.paths
                delegate: Preview {
                    required property int index
                    required property string modelData
                    path: modelData
                    removable: true
                    onRemoved: gallery.take(index)
                }
            }
        }

        Whom {
            id: whom
            x: 8
            width: parent.width - 8
            chat: write.chat
            onDone: write.take()
        }

        Item {
            id: line
            width: parent.width
            height: Math.max(44, roll.height + 14)

            Hale.Horizon {
                id: horizon
                anchors { left: parent.left; leftMargin: ring.width / 2; right: parent.right; bottom: parent.bottom }
            }
            Hale.Ring {
                id: ring
                anchors.bottom: parent.bottom
                phase: Hale.Session.phase
            }
            Flickable {
                id: roll
                anchors { left: ring.right; leftMargin: 14; right: signs.left; rightMargin: 10; bottom: parent.bottom; bottomMargin: 9 }
                height: Math.min(write.most, input.contentHeight)
                contentHeight: input.contentHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height

                function follow(at: rect): void {
                    if (at.y < contentY) {
                        contentY = at.y;
                    } else if (at.y + at.height > contentY + height) {
                        contentY = at.y + at.height - height;
                    }
                }

                TextEdit {
                    id: input
                    width: roll.width
                    height: Math.max(contentHeight, roll.height)
                    focus: true
                    activeFocusOnTab: true
                    textFormat: TextEdit.PlainText
                    wrapMode: TextEdit.Wrap
                    color: Hale.Look.text
                    selectionColor: Hale.Look.selection
                    selectedTextColor: Hale.Look.text
                    font.family: Hale.Look.textFont
                    font.pixelSize: Hale.Look.type(16)
                    selectByMouse: true
                    cursorDelegate: Rectangle {
                        visible: input.activeFocus
                        width: 2
                        color: Hale.Look.accent
                    }
                    onCursorRectangleChanged: roll.follow(cursorRectangle)
                    onTextChanged: {
                        write.chat.trouble = "";
                        // as much as the service takes
                        if (length > 8000) {
                            remove(8000, length);
                        }
                    }
                    Accessible.role: Accessible.EditableText
                    Accessible.name: Hale.Words.writeTo(write.chat.who.id, write.chat.who.name)
                    Accessible.multiLine: true

                    Keys.onPressed: event => {
                        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier)) {
                            event.accepted = true;
                            write.send();
                        } else if (event.matches(StandardKey.Paste) && board.hasPicture()) {
                            event.accepted = true;
                            gallery.paste(board.content);
                        } else if (event.matches(StandardKey.Paste) && Array.from(board.formats, String).includes("text/uri-list")
                                && Array.from(board.contentFormat("text/uri-list")).some(url => Hale.Format.picturePath(String(url)) !== "")) {
                            event.accepted = true;
                            gallery.addAll(board.contentFormat("text/uri-list"));
                        } else if (event.key === Qt.Key_Tab && event.modifiers === Qt.NoModifier) {
                            event.accepted = true;
                            nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason);
                        } else if (event.key === Qt.Key_Backtab && !(event.modifiers & Qt.ControlModifier)) {
                            event.accepted = true;
                            nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason);
                        }
                    }
                }
                Hale.Copy {
                    visible: input.text === "" && input.preeditText === ""
                    width: roll.width
                    elide: Text.ElideRight
                    color: Hale.Look.text3
                    text: write.chat.runs ? Hale.Session.word : write.chat.blank ? Hale.Words.writeTo(write.chat.who.id, write.chat.who.name) : Hale.Words.goOnWriting
                    Accessible.ignored: true
                }
            }
            Row {
                id: signs
                anchors { right: parent.right; bottom: horizon.top; bottomMargin: 5 }
                spacing: 4
                Sign {
                    drawing: "image"
                    text: Hale.Words.addPicture
                    onTriggered: gallery.choose("")
                }
                Sign {
                    drawing: "send"
                    text: Hale.Words.send
                    enabled: !write.chat.busy && (input.text.trim() !== "" || gallery.paths.length > 0)
                    opacity: enabled ? 1 : 0.4
                    onTriggered: write.send()
                }
            }
        }

        // whom one is talking to
        Hale.TextAction {
            x: ring.width + 14
            visible: Hale.Session.assistants.length > 1 || write.chat.who.id !== "memo"
            size: 13
            ink: Hale.Look.text3
            text: write.chat.who.name
            Accessible.description: Hale.Words.whom
            Accessible.expanded: whom.open
            onTriggered: whom.open = !whom.open
        }
    }
}
