/*
    The pictures that go with a question: chosen, dropped or pasted, four at most.
*/
import QtCore
import QtQuick
import QtQuick.Dialogs
import org.halelinux.desktop as Hale
import org.kde.kquickcontrolsaddons as Addons

Item {
    id: album

    readonly property int most: 4
    property var paths: []
    // why one was not taken
    property string trouble: ""
    signal added
    // a picture was chosen for this text
    signal wished(string text)

    function clear(): void {
        paths = [];
        trouble = "";
    }
    function take(at: int): void {
        paths = paths.filter((path, i) => i !== at);
        trouble = "";
    }

    function add(path: string): bool {
        trouble = "";
        if (paths.includes(path)) {
            return true;
        }
        if (paths.length >= most) {
            trouble = Hale.Words.fourPictures;
            return false;
        }
        paths = paths.concat(path);
        added();
        return true;
    }
    // How many were pictures of this computer and found room. Nothing is fetched from elsewhere.
    function addAll(urls: var): int {
        let taken = 0, reason = "";
        for (const url of urls) {
            const path = Hale.Format.picturePath(String(url));
            if (path !== "" && add(path)) {
                taken += 1;
            } else {
                reason = path === "" ? Hale.Words.badPicture : trouble;
            }
        }
        trouble = reason;
        return taken;
    }

    property string wish: ""
    function choose(text: string): void {
        wish = text;
        files.open();
    }

    // The service reads files, so what is pasted becomes one: in the memory of the session, under a few
    // names that are used again and again. One after the other, because each has to be drawn first.
    property var waiting: []
    property bool drawing: false
    readonly property bool pending: drawing || waiting.length > 0
    property int turn: 0
    function paste(image: var): void {
        if (paths.length + waiting.length + (drawing ? 1 : 0) >= most) {
            trouble = Hale.Words.fourPictures;
            return;
        }
        waiting = waiting.concat([image]);
        next();
    }
    function next(): void {
        if (drawing || waiting.length === 0) {
            return;
        }
        board.image = waiting[0];
        waiting = waiting.slice(1);
        const size = Qt.size(board.nativeWidth, board.nativeHeight);
        let path = "";
        do {
            turn = turn % 8 + 1;
            path = decodeURIComponent(String(StandardPaths.writableLocation(StandardPaths.RuntimeLocation)).replace("file://", "")) + "/hale-picture-" + turn + ".png";
        } while (paths.includes(path));
        board.width = size.width;
        board.height = size.height;
        drawing = size.width > 0 && size.height > 0 && board.grabToImage(result => {
            const kept = result.saveToFile(path) && album.add(path);
            album.drawing = false;
            if (!kept && album.trouble === "") {
                album.trouble = Hale.Words.badPicture;
            }
            album.next();
        }, size);
        if (!drawing) {
            trouble = Hale.Words.badPicture;
            next();
        }
    }

    FileDialog {
        id: files
        title: Hale.Words.choosePicture
        fileMode: FileDialog.OpenFiles
        currentFolder: StandardPaths.writableLocation(StandardPaths.PicturesLocation)
        nameFilters: [Hale.Words.pictures + " (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: if (album.addAll(selectedFiles) > 0 && album.wish !== "") {
            album.wished(album.wish);
        }
    }
    Item {
        width: 1
        height: 1
        clip: true
        Addons.QImageItem {
            id: board
            y: 2
            fillMode: Addons.QImageItem.Stretch
        }
    }
}
