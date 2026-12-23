/*
    What the sheet says when Memo is asked although it cannot answer. The way out, if there is one,
    is the block at the end of the line, see Field.qml.
*/
import QtQuick
import org.halelinux.desktop as Hale

Column {
    id: page

    readonly property bool missing: Hale.Session.present && !Hale.Session.configured

    spacing: 12

    Hale.Heading {
        width: parent.width
        size: 32
        wrapMode: Text.Wrap
        text: page.missing ? Hale.Words.setUpTitle : Hale.Words.absentTitle
    }
    Hale.Copy {
        width: Math.min(parent.width, 640)
        wrapMode: Text.Wrap
        text: page.missing ? Hale.Words.setUpText : Hale.Session.present && Hale.Session.detail !== "" ? Hale.Session.detail : Hale.Words.absentText
    }
}
