/*
    Colours, type and distances of the desktop, night or day.

    Values come from the design tokens (Tokens.js); nothing here invents a colour. The mood follows
    the session service when the strip hands it over, and the colour scheme of the system otherwise.
*/
pragma Singleton

import QtQuick
import org.kde.kirigami as Kirigami
import "Tokens.js" as Tokens

Item {
    id: look

    // "night" or "day" when somebody knows better than the colour scheme
    property string wish: ""
    readonly property bool day: wish === "night" || wish === "day" ? wish === "day"
        : Application.styleHints.colorScheme === Qt.ColorScheme.Light
    readonly property var mood: day ? Tokens.moods.day : Tokens.moods.night

    readonly property color sky: mood.sky
    readonly property color base: mood.base
    readonly property color sheet: mood.sheet
    readonly property color panel: mood.panel
    readonly property color raised: mood.raised
    readonly property color hover: mood.hover
    readonly property color text: mood.text
    readonly property color text2: mood.text2
    readonly property color text3: mood.text3
    readonly property color accent: mood.accent
    readonly property color accentText: mood.accentText
    readonly property color selection: mood.selection
    readonly property color ring: mood.ring
    readonly property color red: mood.red
    readonly property color green: mood.green
    readonly property color hairline: mood.hairline
    readonly property color border: mood.border
    readonly property color shadow: mood.shadow
    // the one filled block of a page and the words on it
    readonly property color block: mood.action
    readonly property color blockInk: mood.onAction

    readonly property string headingFont: Tokens.fonts.heading
    readonly property string textFont: Tokens.fonts.text
    readonly property string monoFont: Tokens.fonts.mono
    readonly property real tracking: Tokens.type.headingTracking

    readonly property int radius: Tokens.radius
    readonly property int line: Tokens.line.rest
    readonly property int heavy: Tokens.line.focus

    // The ring, for those who draw it in another way: degrees, and the slip of a half in radii.
    readonly property real ringOpenAt: Tokens.ring.openAt
    readonly property real ringGap: Tokens.ring.openGap
    readonly property real ringArc: Tokens.ring.workingArc
    readonly property real ringCutAt: Tokens.ring.brokenAngle
    readonly property point ringSlip: {
        const cut = ringCutAt * Math.PI / 180, slip = 2 * Tokens.ring.brokenSlip, apart = 2 * Tokens.ring.brokenApart;
        return Qt.point(slip * Math.cos(cut) - apart * Math.sin(cut), slip * Math.sin(cut) + apart * Math.cos(cut));
    }

    // The sky keeps its own colours, because its mood can be fixed.
    readonly property var daySky: Tokens.sky.day
    readonly property color dayRing: Tokens.moods.day.ring
    readonly property color nightSky: Tokens.moods.night.sky

    // The strip: 56 px in all, its line 14 px above the edge of the screen, the ring standing on it.
    readonly property int stripHeight: 56
    readonly property int below: 14
    readonly property int ringSize: Tokens.ring.smallSize
    // from the lower edge of the line up to the baseline of the words on it
    readonly property int wordBase: 14

    // Nothing moves when the system asks for calm.
    readonly property bool still: Kirigami.Units.longDuration <= 1
    readonly property int quick: still ? 0 : Tokens.motion.quick
    readonly property int normal: still ? 0 : Tokens.motion.normal
    readonly property int slow: still ? 0 : Tokens.motion.slow
    readonly property int turn: Tokens.ring.turnSeconds * 1000

    // How far the two corners keep from the edges of a screen of this width.
    function corner(width: real): int {
        return width >= 1600 ? 40 : 28;
    }

    // One colour laid over another, without transparency left.
    function over(ground: color, tint: color): color {
        return Qt.tint(ground, tint);
    }

    function faint(ink: color, alpha: real): color {
        return Qt.rgba(ink.r, ink.g, ink.b, ink.a * alpha);
    }
}
