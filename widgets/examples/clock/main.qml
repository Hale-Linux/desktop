import QtQuick

Item {
    id: clock

    Column {
        anchors.centerIn: parent
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: hale.clock(hale.now)
            color: hale.look.text
            font { family: hale.look.headingFont; pixelSize: Math.round(Math.min(clock.height * 0.42, clock.width * 0.26)) }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: hale.now.toLocaleDateString(Qt.locale(), "d MMMM dddd")
            color: hale.look.text2
            font { family: hale.look.textFont; pixelSize: hale.size(13) }
        }
    }
}
