/*
    The paper of a sheet: it stands on the line, so it has no lower edge. Night draws a hairline,
    day also needs a soft shadow to come off the pale sky.
*/
import QtQuick
import QtQuick.Effects

Item {
    id: paper

    // which upper corners are free; a sheet at the edge of the screen has one
    property bool leftEdge: true
    property bool rightEdge: true
    property bool lifted: true
    readonly property color edge: Look.over(Look.sheet, Look.hairline)

    RectangularShadow {
        visible: paper.lifted
        anchors.fill: parent
        anchors.bottomMargin: -Look.radius
        radius: Look.radius
        blur: 28
        spread: -2
        offset.y: 6
        color: Look.shadow
    }
    Rectangle {
        anchors {
            fill: parent
            leftMargin: paper.leftEdge ? 0 : -1
            rightMargin: paper.rightEdge ? 0 : -1
            bottomMargin: -1
        }
        color: Look.sheet
        border { width: 1; color: paper.edge }
        topLeftRadius: paper.leftEdge ? Look.radius : 0
        topRightRadius: paper.rightEdge ? Look.radius : 0
    }
}
