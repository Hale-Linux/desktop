/*
    What was said, the newest at the bottom. Only what is in sight is laid out, so a long chat is as
    fast as a short one.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

ListView {
    id: said

    required property Chat chat
    // to this chat in Memo's own window
    signal elsewhere
    readonly property var rows: chat.rows
    readonly property int amount: rows.length

    // How high all of it is. The list lays out what fits into its height, so the height may only follow
    // a moment later; it begins with all the room there is.
    property real tall: 100000
    function measure(): void {
        tall = contentHeight;
    }
    onContentHeightChanged: Qt.callLater(measure)

    // From the bottom up: the end stays in sight while an answer grows, and nothing has to be scrolled
    // when a chat opens.
    verticalLayoutDirection: ListView.BottomToTop
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    spacing: 14
    cacheBuffer: 600
    header: Item { width: 1; height: 18 }
    footer: Item { width: 1; height: 24 }
    Accessible.role: Accessible.List
    Accessible.name: chat.title

    // The rows stay when only their words change, so that a selection and the turning ring live on.
    model: ListModel { id: places }
    onAmountChanged: fit()
    Component.onCompleted: fit()
    function fit(): void {
        while (places.count > amount) {
            places.remove(0);
        }
        while (places.count < amount) {
            places.insert(0, {});
        }
    }
    Connections {
        target: said.chat
        function onAtChanged(): void {
            Qt.callLater(said.positionViewAtBeginning);
        }
        function onSentChanged(): void {
            if (said.chat.sent) {
                Qt.callLater(said.positionViewAtBeginning);
            }
        }
    }

    delegate: Message {
        required property int index
        width: said.width
        message: said.rows[said.rows.length - 1 - index] ?? ({})
        newest: index === 0
        chat: said.chat
        onElsewhere: said.elsewhere()
    }

    Hale.Copy {
        parent: said
        anchors.centerIn: parent
        visible: said.chat.loading && said.amount === 0
        color: Hale.Look.text3
        text: Hale.Words.reading
    }
    Rectangle {
        parent: said
        visible: said.contentHeight > said.height
        x: said.width + 4
        width: 2
        radius: 1
        color: Hale.Look.border
        y: said.visibleArea.yPosition * said.height
        height: Math.max(24, said.visibleArea.heightRatio * said.height)
    }

    function scroll(by: real): void {
        contentY = Math.max(originY, Math.min(originY + contentHeight - height, contentY + by));
    }
    activeFocusOnTab: contentHeight > height
    Keys.onUpPressed: scroll(-60)
    Keys.onDownPressed: scroll(60)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) {
            scroll((event.key === Qt.Key_PageUp ? -0.9 : 0.9) * height);
            event.accepted = true;
        }
    }
}
