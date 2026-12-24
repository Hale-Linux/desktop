/*
    The paper of a sheet. It lies free on the screen: four round corners, a hairline around it and a
    soft shadow below.
*/
import QtQuick
import QtQuick.Effects

Item {
    id: paper

    readonly property color edge: Look.over(Look.sheet, Look.hairline)

    RectangularShadow {
        anchors.fill: parent
        radius: Look.round
        blur: 28
        spread: -2
        offset.y: 6
        color: Look.shadow
    }
    Rectangle {
        anchors.fill: parent
        color: Look.sheet
        border { width: 1; color: paper.edge }
        radius: Look.round
    }
}
