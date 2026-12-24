/*
    The paper of a sheet: it stands on the line, so it has no lower edge, or it hangs from it and has
    no upper one. Night draws a hairline, day also needs a soft shadow to come off the pale sky.
*/
import QtQuick
import QtQuick.Effects

Item {
    id: paper

    // which upper corners are free; a sheet at the edge of the screen has one
    property bool leftEdge: true
    property bool rightEdge: true
    property bool upperEdge: true
    property bool lowerEdge: false
    property bool lifted: true
    readonly property color edge: Look.over(Look.sheet, Look.hairline)

    RectangularShadow {
        visible: paper.lifted
        anchors.fill: parent
        anchors { topMargin: paper.upperEdge ? 0 : -Look.radius; bottomMargin: paper.lowerEdge ? 0 : -Look.radius }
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
            topMargin: paper.upperEdge ? 0 : -1
            bottomMargin: paper.lowerEdge ? 0 : -1
        }
        color: Look.sheet
        border { width: 1; color: paper.edge }
        topLeftRadius: paper.leftEdge && paper.upperEdge ? Look.radius : 0
        topRightRadius: paper.rightEdge && paper.upperEdge ? Look.radius : 0
        bottomLeftRadius: paper.leftEdge && paper.lowerEdge ? Look.radius : 0
        bottomRightRadius: paper.rightEdge && paper.lowerEdge ? Look.radius : 0
    }
}
