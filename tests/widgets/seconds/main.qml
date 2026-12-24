import QtQuick

Item {
    readonly property int second: hale.now.getSeconds()
    property int ticks: 0
    onSecondChanged: hale.keep("ticks", ++ticks)
}
