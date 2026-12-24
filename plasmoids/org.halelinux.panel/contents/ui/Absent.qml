/*
    Memo is not set up, or not there.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Column {
    id: absent

    readonly property bool missing: Hale.Session.present && !Hale.Session.configured
    property bool shut: false
    required property Chat chat
    signal chosen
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
    // Another assistant can be there all the same.
    Repeater {
        model: absent.chat.reachable ? absent.chat.others : []
        delegate: Hale.TextAction {
            required property var modelData
            size: 16
            text: Hale.Words.writeTo(modelData.id, modelData.name)
            onTriggered: {
                absent.chat.choose(modelData.id);
                absent.chosen();
            }
        }
    }
    Hale.Copy {
        width: parent.width
        visible: absent.shut
        wrapMode: Text.Wrap
        color: Hale.Look.red
        text: Hale.Words.notOpened
    }
}
