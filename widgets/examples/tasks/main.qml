pragma ComponentBehavior: Bound

import QtQuick

// A widget has no keyboard: new entries come through the assistant, a click marks one as done.
Item {
    id: list

    readonly property var items: hale.kept.items ?? [
        { text: hale.words("Buraya tıkla, bitmiş sayılsın", "Click here to mark it as done"), done: false }
    ]

    function toggle(index) {
        hale.keep("items", items.map((item, at) => at === index ? { text: item.text, done: !item.done } : item));
    }

    Column {
        anchors { fill: parent; margins: 16 }
        spacing: 10

        Text {
            text: hale.words("Yapılacaklar", "To do")
            color: hale.look.text
            font { family: hale.look.headingFont; pixelSize: hale.size(16) }
        }
        Repeater {
            model: list.items
            delegate: Row {
                id: row
                required property var modelData
                required property int index
                spacing: 10

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 14; height: 14; radius: 7
                    color: row.modelData.done ? hale.look.accent : "transparent"
                    border { width: 2; color: hale.look.accent }
                }
                Text {
                    width: list.width - 56
                    elide: Text.ElideRight
                    text: row.modelData.text
                    textFormat: Text.PlainText
                    color: row.modelData.done ? hale.look.text3 : hale.look.text
                    font { family: hale.look.textFont; pixelSize: hale.size(14); strikeout: row.modelData.done }
                }
                TapHandler { onTapped: list.toggle(row.index) }
            }
        }
        Text {
            text: hale.words("Yeni iş ekle", "Add a task")
            color: hale.look.accent
            font { family: hale.look.textFont; pixelSize: hale.size(13) }
            TapHandler { onTapped: hale.ask(hale.words("Yapılacaklar widget'ına şunu ekle: ", "Add this to the to do widget: ")) }
        }
    }
}
