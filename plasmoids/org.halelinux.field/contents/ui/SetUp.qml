/*
    What the sheet says when Memo is asked although it cannot answer. The way out, if there is one,
    is the button at the end of the page, see Field.qml.
*/
import QtQuick
import org.halelinux.desktop as Hale

Column {
    id: page

    readonly property bool missing: Hale.Session.present && !Hale.Session.configured
    // the window for it did not come
    property bool shut: false
    // for a screen reader
    readonly property string spoken: shut ? Hale.Words.notOpened : [title.text, more.text, missing ? Hale.Words.setUp : ""].join(". ")

    spacing: 12

    Hale.Heading {
        id: title
        width: parent.width
        size: 32
        wrapMode: Text.Wrap
        text: page.missing ? Hale.Words.setUpTitle : Hale.Words.absentTitle
    }
    Hale.Copy {
        id: more
        width: Math.min(parent.width, 640)
        wrapMode: Text.Wrap
        text: page.missing ? Hale.Words.setUpText : Hale.Session.present && Hale.Session.detail !== "" ? Hale.Session.detail : Hale.Words.absentText
    }
    Hale.Copy {
        width: Math.min(parent.width, 640)
        visible: page.shut
        wrapMode: Text.Wrap
        color: Hale.Look.red
        text: Hale.Words.notOpened
    }
}
