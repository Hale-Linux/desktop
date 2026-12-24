/*
    Memo is not set up, or not there.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: absent

    readonly property bool missing: Hale.Session.present && !Hale.Session.configured
    property bool shut: false
    required property Chat chat
    signal chosen
    // to another window
    signal away

    Column {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 12

        Hale.Ring {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 44
            phase: "off"
        }
        Item { width: 1; height: 2 }

        Hale.Heading {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            size: 24
            wrapMode: Text.Wrap
            text: absent.missing ? Hale.Words.setUpTitle : Hale.Words.absentTitle
        }
        Hale.Copy {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            size: 15
            text: absent.missing ? Hale.Words.setUpText : Hale.Words.absentText
        }
        Item { width: 1; height: 4; visible: absent.missing }
        Hale.Block {
            visible: absent.missing
            anchors.horizontalCenter: parent.horizontalCenter
            text: Hale.Words.setUp
            onTriggered: Hale.Session.openAssistant(() => {
                absent.shut = false;
                absent.away();
            }, () => absent.shut = true)
        }
        // Another assistant can be there all the same.
        Repeater {
            model: absent.chat.reachable ? absent.chat.others : []
            delegate: Hale.Push {
                anchors.horizontalCenter: parent?.horizontalCenter
                required property var modelData
                size: 15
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
}
