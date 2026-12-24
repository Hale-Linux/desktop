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
    // How many were pictures of this computer. Nothing is fetched from elsewhere.
    function addAll(urls: var): int {
        let taken = 0;
        for (const url of urls) {
            const path = Hale.Format.picturePath(String(url));
            if (path === "") {
                trouble = Hale.Words.badPicture;
            } else if (add(path)) {
                taken += 1;
            }
        }
        return taken;
    }

    property string wish: ""
    function choose(text: string): void {
        wish = text;
        files.open();
    }

    // The service reads files, so what is pasted becomes one: in the memory of the session, under a few
    // names that are used again and again.
    property int turn: 0
    function paste(image: var): void {
        board.image = image;
        const size = Qt.size(board.nativeWidth, board.nativeHeight);
        if (size.width < 1 || size.height < 1) {
            trouble = Hale.Words.badPicture;
            return;
        }
        board.width = size.width;
        board.height = size.height;
        turn = turn % 8 + 1;
        const path = decodeURIComponent(String(StandardPaths.writableLocation(StandardPaths.RuntimeLocation)).replace("file://", "")) + "/hale-picture-" + turn + ".png";
        const kept = board.grabToImage(result => {
            if (result.saveToFile(path)) {
                album.paths = album.paths.filter(one => one !== path);
                album.add(path);
            } else {
                album.trouble = Hale.Words.badPicture;
            }
        }, size);
        if (!kept) {
            trouble = Hale.Words.badPicture;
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
