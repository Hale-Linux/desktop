// What a person changed about the looks, as the session hands it over (look.json of hale-design). It
// went through checks there already. It goes through them once more here, because a broken file must
// not cost anybody the words they read or the way back: every value that is missing, of the wrong
// kind or out of its limits becomes one that works.
.pragma library
.import "Tokens.js" as Tokens

const number = (value, least, most, otherwise) =>
    typeof value === "number" && Number.isFinite(value) ? Math.max(least, Math.min(most, value)) : otherwise;
const one = (value, among) => among.includes(value) ? value : among[0];
const object = value => value !== null && typeof value === "object" && !Array.isArray(value) ? value : {};
const isColor = value => typeof value === "string" && /^#[0-9a-f]{6}([0-9a-f]{2})?$/i.test(value);
const family = (value, otherwise) => typeof value === "string" && /^[^\x00-\x1f"';<>{}]{1,80}$/.test(value) ? value : otherwise;

function parts(color) {
    return [1, 3, 5].map(at => parseInt(color.slice(at, at + 2), 16));
}
function written(rgb) {
    return "#" + rgb.map(v => Math.round(v).toString(16).padStart(2, "0")).join("").toUpperCase();
}
function mixed(a, b, share) {
    const x = parts(a), y = parts(b);
    return written(x.map((v, i) => v + (y[i] - v) * share));
}

// as WCAG 2 defines them
function light(color) {
    const [r, g, b] = parts(color).map(v => v / 255).map(v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4));
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}
function contrast(a, b) {
    const x = light(a), y = light(b);
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
}

// The colour itself when it can be told from all these grounds, otherwise the nearest one that can.
function legible(ink, grounds, least) {
    const worst = color => Math.min(...grounds.map(ground => contrast(color, ground)));
    if (worst(ink) >= least) {
        return ink;
    }
    const end = worst("#FFFFFF") > worst("#000000") ? "#FFFFFF" : "#000000";
    for (let share = 0.1; share < 1; share += 0.1) {
        const next = mixed(ink, end, share);
        if (worst(next) >= least) {
            return next;
        }
    }
    return end;
}

// Things that are painted on: nothing may shine through them.
const grounds = ["sky", "base", "sheet", "panel", "raised", "hover"];
const inks = ["text", "text2", "text3", "accentText", "red", "green"];

// look.json writes #RRGGBBAA like tokens.json, Qt reads #AARRGGBB.
function forQt(color) {
    return color.length === 9 ? "#" + color.slice(7) + color.slice(1, 7) : color;
}

function mood(given, own) {
    const out = Object.assign({}, own);
    for (const name in own) {
        if (isColor(given[name])) {
            out[name] = grounds.includes(name) || inks.includes(name) || ["ring", "accent", "action", "onAction"].includes(name)
                ? given[name].slice(0, 7) : forQt(given[name]);
        }
    }
    // Words stand on the sky, on paper and on what is raised from it. When those are so far apart that
    // no ink suits all of them, paper follows the sky.
    const floor = ["sky", "base", "sheet", "panel"];
    if (Math.max(contrast("#FFFFFF", out.sky), contrast("#000000", out.sky)) < 4.5) {
        out.sky = own.sky;
    }
    const dark = light(out.sky) < 0.18;
    for (const name of floor) {
        if ((light(out[name]) < 0.18) !== dark) {
            out[name] = out.sky;
        }
    }
    const under = floor.map(name => out[name]);
    for (const name of inks) {
        out[name] = legible(out[name], under, 4.5);
    }
    out.ring = legible(out.ring, under, 3);
    out.accent = legible(out.accent, under, 3);
    out.action = legible(out.action, [out.sheet], 3);
    out.onAction = legible(out.onAction, [out.action], 4.5);
    return out;
}

function colors(given, own) {
    const out = Object.assign({}, own);
    for (const name in own) {
        if (isColor(given[name])) {
            out[name] = given[name].slice(0, 7);
        }
    }
    return out;
}

// The night sky of a design, null for that of Hale: only the colours from top to bottom make another one.
function tint(given) {
    if (!["top", "middle", "bottom"].every(name => isColor(given[name]))) {
        return null;
    }
    return colors(given, Object.assign({ top: "", middle: "", bottom: "" }, Tokens.sky.night));
}

function strip(given) {
    return {
        top: given.position === "top",
        compact: given.width === "compact",
        floating: given.floating === true,
        height: Math.round(number(given.height, 40, 96, 56)),
        opacity: number(given.opacity, 0.35, 1, 1),
        ground: given.ground === true,
        clock: one(given.clock, ["", "24h", "12h"]),
        date: given.date === true,
        // null: the person did not choose any, so those of the desktop stay
        apps: Array.isArray(given.apps) ? given.apps.filter(app => typeof app === "string" && /^[\w.@+-]{1,200}\.desktop$/.test(app)).slice(0, 24) : null,
        marks: one(given.marks, ["color", "line"])
    };
}

// The finished design for the text of the property Look; that of Hale for an empty or a broken one.
function read(json) {
    let given = {};
    try {
        given = object(JSON.parse(json || "{}"));
    } catch (error) {
        given = {};
    }
    const moods = object(given.moods), sky = object(given.sky), fonts = object(given.fonts), motion = object(given.motion);
    return {
        moods: { night: mood(object(moods.night), Tokens.moods.night), day: mood(object(moods.day), Tokens.moods.day) },
        daySky: colors(object(sky.day), Tokens.sky.day),
        nightTint: tint(object(sky.night)),
        fonts: { heading: family(fonts.heading, Tokens.fonts.heading), text: family(fonts.text, Tokens.fonts.text), mono: family(fonts.mono, Tokens.fonts.mono) },
        scale: number(given.scale, 0.8, 2, 1),
        radius: Math.round(number(given.radius, 0, 24, Tokens.radius)),
        motion: { quick: number(motion.quick, 0, 1000, Tokens.motion.quick), normal: number(motion.normal, 0, 1000, Tokens.motion.normal),
            slow: number(motion.slow, 0, 2000, Tokens.motion.slow) },
        strip: strip(object(given.strip))
    };
}

// Whether all these inks can be read on a colour.
function clear(ground, inks) {
    return inks.every(ink => contrast(ink, ground) >= 4.45);
}

// How dense a ground has to be at least so that this ink is readable on it whatever lies below.
function dense(ink, ground) {
    for (let share = 0.35; share < 1; share += 0.05) {
        if (["#000000", "#FFFFFF"].every(below => contrast(ink, mixed(below, ground, share)) >= 4.5)) {
            return share;
        }
    }
    return 1;
}

// What to do with the apps on the line when a design wants some, null for a design without a word
// about them. `now` are those on the line, `applied` those the last design put there as one text ("" for
// none) and `own` those of the person from before. Returns null when everything is as it should be.
function appsStep(wanted, now, applied, own) {
    const mark = list => "=" + list.join();
    if (wanted === null) {
        // Whoever changed the line under a design keeps what stands there.
        return applied === "" ? null : { now: mark(now) === applied ? own : now, applied: "", own: [] };
    }
    const next = wanted.map(app => "applications:" + app);
    return mark(next) === applied ? null : { now: next, applied: mark(next), own: applied === "" ? now : own };
}
