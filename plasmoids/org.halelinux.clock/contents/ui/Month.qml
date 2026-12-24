/*
    The date in large type and its month. Left and right turn the pages.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale
import org.kde.kcmutils as KCM

FocusScope {
    id: month

    property date now: new Date()
    // the page that is open, as months since year 0
    property int page: thisPage
    readonly property int thisPage: now.getFullYear() * 12 + now.getMonth()
    readonly property int year: Math.floor(page / 12)
    readonly property int index: page % 12
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7
    readonly property var rows: Hale.Format.weeks(year, index, firstDay)
    // how high it may become
    property real room: 1000
    // A row grows with large text as far as the screen has room for six of them.
    readonly property int row: Math.max(Hale.Look.type(22), Math.min(Math.max(34, Hale.Look.type(34)),
        Math.floor((room - 56 - title.height - weekday.height - turner.height - names.height - settings.implicitHeight) / 6)))
    signal leave

    implicitHeight: column.implicitHeight

    function home(): void {
        page = Qt.binding(() => thisPage);
    }

    function turn(by: int): void {
        page = Math.max(12, Math.min(9999 * 12, page + by));
    }

    Keys.onEscapePressed: leave()
    Keys.onLeftPressed: turn(-1)
    Keys.onRightPressed: turn(1)
    Keys.onUpPressed: turn(-12)
    Keys.onDownPressed: turn(12)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Home) {
            home();
            event.accepted = true;
        } else if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) {
            turn(event.key === Qt.Key_PageUp ? -1 : 1);
            event.accepted = true;
        }
    }

    Column {
        id: column
        width: parent.width

        Hale.Heading {
            id: title
            // the longest months in large type need all of the width
            width: parent.width
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 20
            size: 44
            text: Qt.locale().toString(month.now, Hale.Format.dayMonthPattern(Qt.locale().dateFormat(Locale.LongFormat)))
        }
        Hale.Copy {
            id: weekday
            topPadding: 2
            color: Hale.Look.text3
            text: Qt.locale().toString(month.now, "dddd")
        }

        Item { width: 1; height: 26 }

        Item {
            id: turner
            width: parent.width
            height: Math.max(28, Hale.Look.type(28))

            Hale.Copy {
                anchors.verticalCenter: parent.verticalCenter
                weight: Font.DemiBold
                color: Hale.Look.text
                text: Qt.locale().standaloneMonthName(month.index, Locale.LongFormat) + " " + month.year
            }
            Row {
                anchors { right: parent.right; rightMargin: -4; verticalCenter: parent.verticalCenter }
                spacing: 4
                PageTurn { name: "left"; label: Hale.Words.earlier; onTriggered: month.turn(-1) }
                PageTurn { name: "right"; label: Hale.Words.later; onTriggered: month.turn(1) }
            }
        }

        Item { width: 1; height: 10 }

        Row {
            id: names
            Repeater {
                model: 7
                delegate: Hale.Copy {
                    required property int index
                    width: month.width / 7
                    horizontalAlignment: Text.AlignHCenter
                    size: 13
                    color: Hale.Look.text3
                    text: Qt.locale().standaloneDayName((month.firstDay + index) % 7, Locale.ShortFormat)
                }
            }
        }

        Item { width: 1; height: 6 }

        // Six rows of room, so the page does not jump between months.
        Item {
            width: parent.width
            height: 6 * month.row

            Column {
                width: parent.width
                Repeater {
                    model: month.rows
                    delegate: Row {
                        id: week
                        required property var modelData
                        Repeater {
                            model: week.modelData
                            delegate: Item {
                                id: day

                                required property int modelData
                                readonly property bool today: modelData === month.now.getDate() && month.page === month.thisPage

                                width: month.width / 7
                                height: month.row

                                Hale.Copy {
                                    id: figure
                                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Math.round(month.row / 7) }
                                    visible: day.modelData > 0
                                    size: 15
                                    weight: day.today ? Font.DemiBold : Font.Normal
                                    color: day.today ? Hale.Look.text : Hale.Look.text2
                                    text: day.modelData
                                }
                                Rectangle {
                                    visible: day.today
                                    anchors { horizontalCenter: parent.horizontalCenter; top: figure.bottom; topMargin: 2 }
                                    width: Math.max(30, Hale.Look.type(30))
                                    height: Hale.Look.heavy
                                    color: Hale.Look.accent
                                }
                            }
                        }
                    }
                }
            }
        }

        Item { width: 1; height: 14 }

        Item {
            width: parent.width
            height: settings.implicitHeight

            Hale.TextAction {
                id: settings
                text: Hale.Words.clockSettings
                onTriggered: {
                    month.leave();
                    KCM.KCMLauncher.openSystemSettings("kcm_clock");
                }
            }
            Hale.TextAction {
                anchors.right: parent.right
                visible: month.page !== month.thisPage
                text: Hale.Words.toToday
                onTriggered: month.home()
            }
        }
    }
}
