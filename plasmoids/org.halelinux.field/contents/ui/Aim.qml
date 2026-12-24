/*
    Which chat a question goes to. A click changes it: a new one, or the last one.
*/
import QtQuick
import org.halelinux.desktop as Hale

Hale.TextAction {
    id: aim

    required property Pages pages
    property string typed

    activeFocusOnTab: false
    size: 14
    ink: Hale.Look.text3
    text: pages.aim(typed)
    Accessible.description: Hale.Words.changeChat
    onTriggered: pages.turn()
}
