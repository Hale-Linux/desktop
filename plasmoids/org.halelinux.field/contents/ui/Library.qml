/*
    What can be opened: the pinned applications, the ones used often, all of them, and what the
    search finds. The models are Plasma's own.
*/
pragma ComponentBehavior: Bound

import QtCore
import QtQml
import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker

Item {
    id: library

    required property PlasmoidItem applet
    property string typed

    readonly property alias pinned: root.favoritesModel
    readonly property alias often: often
    // one row per group of the menu, with its applications in modelForRow()
    readonly property alias groups: root
    // null until something was searched for the first time
    property var results: null
    readonly property bool searching: search.querying

    // A person's own folders by the names they have on the disk. Plasma's search misses them when
    // the name begins with İ.
    property var folders: []
    function look(): void {
        const home = String(StandardPaths.writableLocation(StandardPaths.HomeLocation));
        folders = [StandardPaths.DesktopLocation, StandardPaths.DocumentsLocation, StandardPaths.DownloadLocation,
            StandardPaths.PicturesLocation, StandardPaths.MusicLocation, StandardPaths.MoviesLocation]
            .map(kind => String(StandardPaths.writableLocation(kind)))
            .filter(url => url !== "" && url !== home)
            .map(url => ({ title: decodeURIComponent(url.split("/").pop()), detail: "", group: Hale.Words.folders, icon: "folder",
                app: "", url: url, sum: false, deed: false, bare: false, own: true, source: null }));
    }

    // Whether the results belong to what is typed now: old ones stay on the screen until new ones
    // arrive, and Enter must not open them.
    readonly property bool fresh: answered && search.query === typed
    property bool answered: false
    signal refreshed

    visible: false

    function settle(): void {
        answered = true;
        refreshed();
    }

    // What was found, best first, as plain values: the rows on the screen stay while the next ones
    // are being searched.
    function found(typed: string, most: int): var {
        const rows = [];
        for (let i = 0; i < raw.count; ++i) {
            const one = raw.objectAt(i) as Raw;
            if (one) {
                rows.push(one.row());
            }
        }
        const named = folders.filter(folder => Hale.Ranking.fit(folder, typed) < 4);
        if (centre.count > 0) {
            named.push({ title: Hale.Words.looks, detail: Hale.Words.looksDetail, group: Hale.Words.settings, icon: "hale", app: "applications:" + centre.favorites[0],
                url: "hale:look", sum: false, deed: false, bare: false, look: true, source: null, open: centre.look });
        }
        return Hale.Ranking.order(named.concat(rows), typed, most);
    }

    component Raw: QtObject {
        id: one

        required property int index
        required property var model

        function row(): var {
            const app = String(model.favoriteId ?? ""), url = String(model.url ?? "");
            return { title: String(model.display ?? ""), detail: String(model.description ?? ""), group: String(model.group ?? ""),
                icon: model.decoration, app: app, url: app.includes("?action=") ? app : url,
                sum: model.decoration === "accessories-calculator" && app === "", deed: app.includes("?action="),
                bare: app === "" && url === "", source: one };
        }
    }
    Instantiator {
        id: raw
        model: library.results
        delegate: Raw {}
    }

    Kicker.RootModel {
        id: root

        autoPopulate: false
        appletInterface: library.applet
        appNameFormat: 0
        flat: true
        sorted: true
        showSeparators: false
        showRootSeparator: false
        showTopLevelItems: true
        showAllApps: false
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showRecentFolders: false
        showPowerSession: false
        showFavoritesPlaceholder: false

        Component.onCompleted: {
            favoritesModel.initForClient("org.halelinux.field.favorites.instance-" + Plasmoid.id);
            if (!Plasmoid.configuration.favoritesFilled) {
                if (favoritesModel.count < 1) {
                    favoritesModel.portOldFavorites(Plasmoid.configuration.favorites);
                }
                Plasmoid.configuration.favoritesFilled = true;
            }
        }
    }

    // Hale Center, if it is there: its page about the look has no entry of its own among the settings.
    Kicker.SimpleFavoritesModel {
        id: centre

        favorites: ["org.halelinux.center.desktop"]

        function look(): bool {
            const actions = Array.from(data(index(0, 0), Qt.UserRole + 9) ?? []);
            const page = actions.find(action => action.actionId === "_kicker_jumpListAction" && ["Görünüm", "Look"].includes(action.text));
            return page ? trigger(0, page.actionId, page.actionArgument) : trigger(0, "", null);
        }
    }

    Kicker.RecentUsageModel {
        id: often
        favoritesModel: root.favoritesModel
        shownItems: Kicker.RecentUsageModel.OnlyApps
        ordering: 1 // by how often
    }

    Kicker.RunnerModel {
        id: search

        appletInterface: library.applet
        favoritesModel: root.favoritesModel
        mergeResults: true
        // What a person looks for here. The rest of KRunner stays out: it would only make the list
        // longer and the search slower.
        runners: ["krunner_services", "krunner_systemsettings", "calculator", "krunner_sessions", "krunner_powerdevil",
            "locations", "krunner_placesrunner", "krunner_recentdocuments", "baloosearch", "windows"]
        query: library.typed
        onQueryChanged: library.answered = false
        onCountChanged: library.results = count > 0 ? modelForRow(0) : null
        onAnyRunnerFinished: library.settle()
        onRequestUpdateQuery: query => library.rewritten(query)
    }
    // a runner wants to go on with another text
    signal rewritten(string text)

    Binding {
        target: library.results
        when: library.results !== null
        property: "limit"
        value: 40
    }
    Connections {
        target: library.results
        function onModelReset(): void {
            library.settle();
        }
        function onRowsInserted(): void {
            library.settle();
        }
        function onDataChanged(): void {
            library.settle();
        }
    }
}
