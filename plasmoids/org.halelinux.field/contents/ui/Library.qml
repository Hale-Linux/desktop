/*
    What can be opened: the pinned applications, the ones used often, all of them, and what the
    search finds. The models are Plasma's own.
*/
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker

Item {
    id: library

    required property PlasmoidItem applet
    property alias query: search.query

    readonly property alias pinned: root.favoritesModel
    readonly property alias often: often
    // one row per group of the menu, with its applications in modelForRow()
    readonly property alias groups: root
    // null until something was searched for the first time
    property var results: null
    readonly property bool searching: search.querying

    // Whether the results belong to what is typed now: old ones stay on the screen until new ones
    // arrive, and Enter must not open them.
    property bool fresh: false
    signal refreshed

    visible: false

    function settle(): void {
        fresh = true;
        refreshed();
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
        onQueryChanged: library.fresh = false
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
        value: 7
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
