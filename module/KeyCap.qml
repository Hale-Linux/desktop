/*
    A key on the keyboard. A box always means a key, never a button.
*/
import QtQuick

Item {
    id: cap

    property alias text: label.text
    property color ink: Look.text
    readonly property color edge: Look.over(Look.sheet, Look.border)

    implicitWidth: Math.max(implicitHeight, label.implicitWidth + 18)
    implicitHeight: 30
    Accessible.role: Accessible.StaticText
    Accessible.name: text

    Rectangle {
        anchors.fill: parent
        radius: Look.radius
        color: cap.edge
    }
    Rectangle {
        anchors { fill: parent; leftMargin: 1; rightMargin: 1; topMargin: 1; bottomMargin: 3 }
        radius: Look.radius - 1
        color: Look.sheet
    }
    Copy {
        id: label
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -1 }
        size: 14
        weight: Font.Medium
        color: cap.ink
        Accessible.ignored: true
    }
}
