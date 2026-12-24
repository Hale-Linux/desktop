/*
    Colours, type and distances of the desktop, night or day.

    Values come from the design tokens (Tokens.js), and from what the person changed about them
    (Design.js); nothing here invents a colour. The mood and the changes of the person come from the
    session service when the strip hands them over. Without it, as on the lock screen, which has to
    look the same for everybody, the colour scheme of the system and the tokens decide.
*/
pragma Singleton

import QtQuick
import org.kde.kirigami as Kirigami
import "Design.js" as Design
import "Tokens.js" as Tokens

Item {
    id: look

    // "night" or "day" when somebody knows better than the colour scheme
    property string wish: ""
    readonly property bool day: wish === "night" || wish === "day" ? wish === "day"
        : Application.styleHints.colorScheme === Qt.ColorScheme.Light
    // the property Look of the session, JSON
    property string wishes: ""
    readonly property var design: Design.read(wishes)
    readonly property var mood: day ? design.moods.day : design.moods.night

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

    readonly property string headingFont: design.fonts.heading
    readonly property string textFont: design.fonts.text
    readonly property string monoFont: design.fonts.mono
    readonly property real textScale: design.scale
    readonly property real tracking: Tokens.type.headingTracking

    // What is small, what can be pressed, and a sheet: each a little rounder than the one before. A
    // design without round corners has none anywhere.
    readonly property int radius: design.radius
    readonly property int soft: radius === 0 ? 0 : Math.max(radius, Math.min(12, radius + 5))
    readonly property int round: radius === 0 ? 0 : Math.max(radius, Math.min(18, radius + 9))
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
    readonly property var daySky: design.daySky
    // null: the night of Hale, whose colours are in the shader itself
    readonly property var nightTint: design.nightTint
    readonly property color dayRing: design.moods.day.ring
    readonly property color nightRing: design.moods.night.ring
    readonly property color nightSky: design.moods.night.sky

    // Lines over a colour of which only the lightness is known. They are the same in every mood and every design.
    readonly property color darkInk: Tokens.moods.day.text
    readonly property color lightInk: Tokens.moods.night.text

    // The strip: everything on it has its middle on one line, and stands in places of the same height.
    readonly property var strip: design.strip
    // The strip says where it really stands, which can differ from what was wished.
    property bool above: strip.top
    readonly property int stripHeight: strip.height
    readonly property int placeHeight: Math.min(40, stripHeight - 12)
    readonly property int ringSize: Tokens.ring.smallSize
    // Words on the strip grow with all others, as far as it has room for them.
    readonly property real stripScale: Math.min(textScale, (placeHeight - 8) / 20)
    // from a sheet to the strip and to the edges of the screen
    readonly property int apart: 8
    // how dense the ground behind the words has to be over something unknown
    readonly property real density: Math.max(...["text", "text2", "text3"].map(name => Design.dense(mood[name], mood.sky)))
    // whether the words can be read on the living sky itself, where the strip stands
    readonly property bool clear: {
        const place = above ? "top" : "bottom", stop = day ? daySky[place] : nightTint ? nightTint[place] : mood.sky;
        return Design.clear(stop, [mood.text, mood.text2, mood.text3]);
    }
    readonly property bool lineMarks: strip.marks === "line"

    // the mark of an open application, half way between it and the edge of the strip
    function markY(size: real): real {
        return Math.round((3 * stripHeight + size) / 4 - 1.5);
    }

    // Nothing moves when the system asks for calm.
    readonly property bool still: Kirigami.Units.longDuration <= 1
    readonly property int quick: still ? 0 : design.motion.quick
    readonly property int normal: still ? 0 : design.motion.normal
    readonly property int slow: still ? 0 : design.motion.slow
    readonly property int turn: Tokens.ring.turnSeconds * 1000

    // A size of text as the person wants it.
    function type(size: real): int {
        return Math.round(size * textScale);
    }

    // One colour laid over another, without transparency left.
    function over(ground: color, tint: color): color {
        return Qt.tint(ground, tint);
    }

    function faint(ink: color, alpha: real): color {
        return Qt.rgba(ink.r, ink.g, ink.b, ink.a * alpha);
    }
}
