/*
    A picture that fills the screen: a file, or the folder of a wallpaper that has one for the day and
    one for the night in several sizes.
*/
import QtQuick
import Qt.labs.folderlistmodel
import "Pictures.js" as Pictures

Item {
    id: picture

    // a path or an address
    property string place
    property bool day: false
    signal lost

    readonly property bool folder: !Pictures.isFile(place)
    readonly property string base: Pictures.address(place)
    readonly property size need: Qt.size(Math.max(1, width) * Screen.devicePixelRatio, Math.max(1, height) * Screen.devicePixelRatio)
    // the one of the folder that fits
    property url found
    readonly property url file: folder ? found : base

    function choose(): void {
        if (!folder) {
            return;
        }
        const names = [];
        for (let i = 0; i < files.count; ++i) {
            names.push(files.get(i, "fileName"));
        }
        const best = Pictures.best(names, need.width, need.height);
        if (best !== "") {
            found = files.folder + "/" + best;
        } else if (dark.running) {
            return;
        } else if (!files.other) {
            // without a picture for this time of day the other one has to do
            files.other = true;
        } else {
            lost();
        }
    }
    onNeedChanged: Qt.callLater(choose)
    onDayChanged: {
        files.other = false;
        dark.restart();
    }
    onPlaceChanged: {
        files.other = false;
        dark.restart();
    }

    FolderListModel {
        id: files
        property bool other: false
        folder: picture.folder && picture.base !== "" ? picture.base + "/contents/" + (picture.day !== other ? "images" : "images_dark") : ""
        nameFilters: ["*.jxl", "*.png", "*.jpg", "*.jpeg", "*.webp", "*.avif"]
        showDirs: false
        onStatusChanged: if (status === FolderListModel.Ready) {
            Qt.callLater(picture.choose);
        }
        onCountChanged: Qt.callLater(picture.choose)
    }
    // Reading a folder takes a moment, and an empty one says nothing at all.
    Timer {
        id: dark
        interval: 700
        running: true
        onTriggered: Qt.callLater(picture.choose)
    }
    Connections {
        target: files
        function onOtherChanged(): void {
            if (files.other) {
                dark.restart();
            }
        }
    }

    Image {
        anchors.fill: parent
        source: picture.file
        sourceSize: picture.need
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // the old one stays until the new one is there
        retainWhileLoading: true
        cache: false
        onStatusChanged: if (status === Image.Error) {
            picture.lost();
        }
    }
}
