/*
    What the desktop shows: the living sky, a picture of Hale, or one of the person.
*/
pragma ComponentBehavior: Bound

import QtCore
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import org.halelinux.desktop as Hale
import org.kde.kirigami as Kirigami
import "Pictures.js" as Pictures

ColumnLayout {
    id: page

    property string cfg_Kind
    property string cfg_Picture
    property string cfg_Color
    property string cfg_Mood
    property alias cfg_ShowState: state.checked
    property alias formLayout: form
    // One's own picture stays on offer while another one is looked at.
    property string own: ""

    // by day on the left, by night on the right, when it follows the time
    readonly property bool halves: cfg_Mood !== "night" && cfg_Mood !== "day"

    function take(): void {
        if (cfg_Kind === "picture" && cfg_Picture !== "" && Pictures.isFile(cfg_Picture)) {
            own = cfg_Picture;
        }
    }
    onCfg_PictureChanged: take()
    onCfg_KindChanged: take()

    spacing: Kirigami.Units.largeSpacing

    component Halves: Item {
        id: both
        property string place
        Picture {
            anchors.fill: parent
            place: both.place
            day: page.cfg_Mood !== "night"
        }
        Item {
            visible: page.halves
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
            width: parent.width / 2
            clip: true
            Picture {
                x: -parent.width
                width: both.width
                height: both.height
                place: both.place
            }
        }
    }

    component Small: ShaderEffectSource {
        id: small
        property bool day
        implicitWidth: 176
        implicitHeight: 99
        live: false
        textureSize: Qt.size(704, 396)
        sourceItem: Sky {
            width: 1408
            height: 792
            day: small.day
            Component.onCompleted: later.start()
        }
        Timer {
            id: later
            interval: 250
            onTriggered: small.scheduleUpdate()
        }
    }

    Flow {
        Layout.fillWidth: true
        Layout.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing * 2
        Accessible.role: Accessible.Grouping
        Accessible.name: Hale.Words.say("Duvar kâğıdı", "Wallpaper")

        Choice {
            title: Hale.Words.say("Canlı gökyüzü", "Living sky")
            chosen: page.cfg_Kind !== "picture" && page.cfg_Kind !== "color"
            onPicked: page.cfg_Kind = "sky"
            Small {
                day: page.cfg_Mood !== "night"
            }
            Item {
                visible: page.halves
                x: parent.width / 2
                width: parent.width / 2
                height: parent.height
                clip: true
                Small {
                    x: -parent.width
                    day: false
                }
            }
        }
        Repeater {
            model: FolderListModel {
                folder: Pictures.address(String(StandardPaths.locate(StandardPaths.GenericDataLocation, "wallpapers/Hale", StandardPaths.LocateDirectory)).replace(/\/Hale\/?$/, ""))
                nameFilters: ["Hale*"]
                showFiles: false
                showDirs: true
            }
            delegate: Choice {
                id: one
                required property string fileName
                required property url fileUrl
                title: Pictures.names[fileName] ? Hale.Words.say(...Pictures.names[fileName]) : fileName
                chosen: page.cfg_Kind === "picture" && Pictures.folderOf(page.cfg_Picture) === fileName
                onPicked: {
                    page.cfg_Picture = decodeURIComponent(String(fileUrl).replace("file://", ""));
                    page.cfg_Kind = "picture";
                }
                Halves {
                    anchors.fill: parent
                    place: String(one.fileUrl)
                }
            }
        }
        Choice {
            visible: page.cfg_Kind === "color"
            title: Hale.Words.say("Renk", "Colour")
            chosen: visible
            Rectangle {
                anchors.fill: parent
                color: /^#[0-9a-f]{6}$/i.test(page.cfg_Color) ? page.cfg_Color : "transparent"
            }
        }
        Choice {
            visible: page.own !== ""
            title: Hale.Words.say("Kendi resmin", "Your picture")
            chosen: page.cfg_Kind === "picture" && page.cfg_Picture === page.own
            onPicked: {
                page.cfg_Picture = page.own;
                page.cfg_Kind = "picture";
            }
            Picture {
                anchors.fill: parent
                place: page.own
            }
        }
        Choice {
            title: page.own === "" ? Hale.Words.say("Kendi resmini seç", "Choose your own") : Hale.Words.say("Başka bir resim seç", "Choose another")
            onPicked: files.open()
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 32
                height: 32
                source: "folder-pictures-symbolic"
            }
        }
    }

    FileDialog {
        id: files
        title: Hale.Words.say("Resim seç", "Choose a picture")
        currentFolder: StandardPaths.writableLocation(StandardPaths.PicturesLocation)
        nameFilters: [Hale.Words.say("Resimler", "Pictures") + " (*.png *.jpg *.jpeg *.webp *.avif *.jxl *.heic *.bmp)"]
        onAccepted: {
            page.cfg_Picture = decodeURIComponent(String(selectedFile).replace("file://", ""));
            page.cfg_Kind = "picture";
        }
    }

    Kirigami.FormLayout {
        id: form
        Layout.fillWidth: true

        QQC2.ComboBox {
            Kirigami.FormData.label: Hale.Words.say("Gece ve gündüz:", "Night and day:")
            visible: page.cfg_Kind !== "color" && !(page.cfg_Kind === "picture" && Pictures.isFile(page.cfg_Picture))
            textRole: "text"
            valueRole: "value"
            model: [
                { value: "auto", text: Hale.Words.say("Günün saatine göre", "By the time of day") },
                { value: "night", text: Hale.Words.say("Hep gece", "Always night") },
                { value: "day", text: Hale.Words.say("Hep gündüz", "Always day") }
            ]
            currentIndex: Math.max(0, model.findIndex(entry => entry.value === page.cfg_Mood))
            onActivated: page.cfg_Mood = currentValue
        }
        QQC2.CheckBox {
            id: state
            text: page.cfg_Kind === "picture" || page.cfg_Kind === "color"
                ? Hale.Words.say("Memo çalışırken üstünde halkası dönsün", "Memo’s ring turns over it while it works")
                : Hale.Words.say("Halka, Memo’nun ne yaptığını göstersin", "The ring shows what Memo is doing")
        }
    }
    Item {
        Layout.fillHeight: true
    }
}
