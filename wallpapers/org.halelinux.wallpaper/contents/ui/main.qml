/*
    The wallpaper: the sky with the great halo, whose ring shows the state of Memo. Instead of the sky
    a picture or a colour can lie there; then the ring appears over it while there is something to show.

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
    // false on the lock screen, and when the person wants the ring calm
    readonly property bool inside: configuration.ShowState !== false
    readonly property string phase: inside ? Hale.Session.phase : "idle"

    readonly property string kind: String(configuration.Kind ?? "sky")
    readonly property string picture: String(configuration.Picture ?? "")
    readonly property string tint: String(configuration.Color ?? "")
    // a picture that is gone or broken leaves the sky, not a black screen
    readonly property bool painted: kind === "picture" && picture !== "" && !broken
    readonly property bool coloured: kind === "color" && /^#[0-9a-f]{6}$/i.test(tint)
    property bool broken: false
    onPictureChanged: broken = false
    onKindChanged: broken = false

    readonly property var shown: ({ place: visible && !painted && !coloured ? Screen.name : "", day: day })
    onShownChanged: Hale.Skies.tell(root, shown.place, shown.day)
    Component.onDestruction: Hale.Skies.tell(root, "", day)

    Loader {
        anchors.fill: parent
        sourceComponent: root.painted ? paper : root.coloured ? colour : GraphicsInfo.api === GraphicsInfo.Software ? plain : sky
    }
    Loader {
        anchors.fill: parent
        active: (root.painted || root.coloured) && root.inside
        sourceComponent: Halo {
            day: root.day
            phase: root.phase
            ink: !root.coloured ? (root.day ? Hale.Look.dayRing : Hale.Look.nightRing)
                : root.lightness(root.tint) > 0.5 ? Hale.Look.darkInk : Hale.Look.lightInk
        }
    }

    function lightness(color: color): real {
        return 0.3 * color.r + 0.59 * color.g + 0.11 * color.b;
    }

    Component {
        id: paper
        Picture {
            place: root.picture
            day: root.day
            onLost: root.broken = true
        }
    }
    Component {
        id: colour
        Rectangle {
            color: root.tint
        }
    }

    Loader {
        // A person can calm the ring and still type on the desktop; the lock screen is another program.
        active: root.inside || Application.name === "plasmashell"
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
