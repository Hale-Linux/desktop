/*
    An area that scrolls when its content is taller, with a thin mark that shows where one is.
*/
import QtQuick

Flickable {
    id: rolls

    default property alias column: holder.data
    property bool atEnd: contentY >= contentHeight - height - 4

    implicitHeight: contentHeight
    contentWidth: width
    contentHeight: holder.childrenRect.height
    boundsBehavior: Flickable.StopAtBounds
    // half a pixel of a letter is no reason to scroll
    interactive: contentHeight > height + 1
    clip: interactive
    pixelAligned: true

    function show(item: Item): void {
        const top = item.mapToItem(holder, 0, 0).y;
        const most = Math.max(0, contentHeight - height);
        if (top < contentY) {
            contentY = Math.min(most, Math.max(0, top));
        } else if (top + item.height > contentY + height) {
            contentY = Math.min(most, top + item.height - height);
        }
    }

    Item {
        id: holder
        width: rolls.width
        height: childrenRect.height
    }

    Rectangle {
        parent: rolls
        visible: rolls.interactive
        anchors.right: parent.right
        width: 2
        radius: 1
        color: Look.border
        y: rolls.contentHeight > 0 ? rolls.height * rolls.contentY / rolls.contentHeight : 0
        height: rolls.contentHeight > 0 ? Math.max(24, rolls.height * rolls.height / rolls.contentHeight) : 0
    }
}
