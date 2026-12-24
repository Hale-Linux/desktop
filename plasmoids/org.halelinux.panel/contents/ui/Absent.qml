/*
    Memo is not set up, or not there.
*/
import QtQuick
import org.halelinux.desktop as Hale

Column {
    id: absent

    readonly property bool missing: Hale.Session.present && !Hale.Session.configured
    property bool shut: false
    spacing: 14

    Hale.Heading {
        width: parent.width
        size: 26
        wrapMode: Text.Wrap
        text: absent.missing ? Hale.Words.setUpTitle : Hale.Words.absentTitle
    }
    Hale.Copy {
        width: parent.width
        wrapMode: Text.Wrap
        text: absent.missing ? Hale.Words.setUpText : Hale.Words.absentText
    }
    Hale.TextAction {
        visible: absent.missing
        size: 16
        text: Hale.Words.setUp
        onTriggered: Hale.Session.openAssistant(() => absent.shut = false, () => absent.shut = true)
    }
    Hale.Copy {
        width: parent.width
        visible: absent.shut
        wrapMode: Text.Wrap
        color: Hale.Look.red
        text: Hale.Words.notOpened
    }
}
