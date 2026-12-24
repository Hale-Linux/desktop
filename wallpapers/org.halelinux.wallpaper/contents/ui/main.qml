/*
    The wallpaper: the sky with the great halo, whose ring shows the state of Memo.

    The sky is drawn once into one texture of the size of the screen and only again when the state
    or the mood changes. While Memo works, a thin strip that follows the ring is drawn on top; at
    rest nothing is.
*/
pragma ComponentBehavior: Bound

import QtQuick
import org.halelinux.desktop as Hale
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    readonly property string mood: String(configuration.Mood ?? "auto")
    readonly property bool day: mood === "auto" ? Hale.Look.day : mood === "day"
    // false on the lock screen
    readonly property bool inside: configuration.ShowState !== false
    readonly property string phase: inside ? Hale.Session.phase : "idle"

    Loader {
        anchors.fill: parent
        sourceComponent: GraphicsInfo.api === GraphicsInfo.Software ? plain : sky
    }

    Loader {
        active: root.inside
        sourceComponent: Hale.Desk {}
    }

    Component {
        id: sky
        Sky {
            day: root.day
            phase: root.phase
        }
    }
    Component {
        id: plain
        PlainSky {
            day: root.day
        }
    }
}
