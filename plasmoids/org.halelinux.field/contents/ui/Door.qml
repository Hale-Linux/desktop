/*
    Coloured text of the sheet that the arrow keys can reach.
*/
import QtQuick
import org.halelinux.desktop as Hale

Hale.TextAction {
    id: door

    required property Cursor cursor
    readonly property bool markable: true

    activeFocusOnTab: false
    marked: cursor.at === door
}
