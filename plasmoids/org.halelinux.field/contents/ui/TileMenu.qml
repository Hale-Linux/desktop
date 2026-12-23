/*
    What a right click on an application of the sheet offers: what the application itself has to
    offer, where to keep it, and the way to remove it.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.extras as PlasmaExtras

PlasmaExtras.Menu {
    id: menu

    required property Library library
    required property var source
    required property int row
    required property string app
    property var actions: []

    readonly property bool kept: library.pinned.isFavorite(app)
    // From the many actions of the stock menu only those of the application and its store page.
    readonly property var own: Array.from(actions ?? []).filter(action =>
        action.actionId === "_kicker_jumpListAction" || String(action.actionId ?? "").startsWith("manageApplication"))
    signal opened

    placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup
    onStatusChanged: if (status === PlasmaExtras.Menu.Closed) {
        Qt.callLater(menu.destroy);
    }

    function popUp(): void {
        openRelative();
    }

    readonly property Instantiator lines: Instantiator {
        model: menu.own
        delegate: PlasmaExtras.MenuItem {
            required property var modelData
            text: modelData.text ?? ""
            icon: modelData.icon ?? ""
            onClicked: {
                menu.source.trigger(menu.row, modelData.actionId, modelData.actionArgument);
                menu.opened();
            }
        }
        onObjectAdded: (index, item) => menu.addMenuItem(item as PlasmaExtras.MenuItem)
        onObjectRemoved: (index, item) => menu.removeMenuItem(item as PlasmaExtras.MenuItem)
    }

    PlasmaExtras.MenuItem {
        text: menu.kept ? Hale.Words.unpin : Hale.Words.pin
        icon: menu.kept ? "window-unpin" : "window-pin"
        onClicked: {
            if (menu.kept) {
                menu.library.pinned.removeFavorite(menu.app);
            } else {
                menu.library.pinned.addFavorite(menu.app);
            }
        }
    }
}
