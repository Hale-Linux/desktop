import QtTest
import org.halelinux.desktop as Hale

// What a person changed is taken as it is while it can be read, and never costs them the desktop.
TestCase {
    name: "Design"

    function read(given) {
        return Hale.Design.read(typeof given === "string" ? given : JSON.stringify(given));
    }

    function test_broken_data() {
        return ["", "{", "null", "[]", "3", '"x"', '{"moods":3,"strip":[],"fonts":null,"motion":"fast","sky":1}'].map(text => ({ tag: text || "empty", text: text }));
    }
    function test_broken(row) {
        compare(JSON.stringify(read(row.text)), JSON.stringify(read({})));
    }

    function test_limits_data() {
        return [
            { tag: "nothing left", strip: { height: 0, opacity: 0 }, scale: 0, height: 40, opacity: 0.35, size: 0.8 },
            { tag: "below zero", strip: { height: -900, opacity: -5 }, scale: -3, height: 40, opacity: 0.35, size: 0.8 },
            { tag: "huge", strip: { height: 1e9, opacity: 99 }, scale: 1e9, height: 96, opacity: 1, size: 2 },
            { tag: "words", strip: { height: "80", opacity: "0" }, scale: "2", height: 56, opacity: 1, size: 1 },
            { tag: "fine", strip: { height: 48, opacity: 0.6 }, scale: 1.2, height: 48, opacity: 0.6, size: 1.2 }
        ];
    }
    function test_limits(row) {
        const got = read({ strip: row.strip, scale: row.scale });
        compare(got.strip.height, row.height);
        compare(got.strip.opacity, row.opacity);
        compare(got.scale, row.size);
    }

    function readable(mood, tag) {
        for (const ground of ["sky", "base", "sheet", "panel"]) {
            for (const ink of ["text", "text2", "text3", "accentText", "red", "green"]) {
                const ratio = Hale.Design.contrast(mood[ink], mood[ground]);
                verify(ratio >= 4.5, `${tag}: ${ink} ${mood[ink]} on ${ground} ${mood[ground]}: ${ratio.toFixed(2)}`);
            }
            verify(Hale.Design.contrast(mood.ring, mood[ground]) >= 3, tag + ": ring on " + ground);
        }
        verify(Hale.Design.contrast(mood.onAction, mood.action) >= 4.5, tag + ": the main action");
    }
    function test_extreme_colors() {
        const names = Object.keys(read({}).moods.night);
        for (const color of ["#000000", "#FFFFFF", "#808080", "#767676", "#FF0000", "#00FF0000"]) {
            const all = {};
            names.forEach(name => all[name] = color);
            const got = read({ moods: { night: all, day: all } });
            readable(got.moods.night, "all " + color);
            readable(got.moods.day, "all " + color);
        }
    }
    function test_any_colors() {
        // the same row of numbers every time
        let seed = 7;
        const next = () => (seed = seed * 48271 % 2147483647) / 2147483647;
        const names = Object.keys(read({}).moods.night);
        for (let turn = 0; turn < 300; turn += 1) {
            const all = {};
            names.forEach(name => all[name] = "#" + Math.floor(next() * 0xffffff).toString(16).padStart(6, "0"));
            readable(read({ moods: { night: all } }).moods.night, "turn " + turn);
        }
    }

    function test_kept() {
        const got = read({ moods: { night: { text: "#FFEEDD" } }, strip: { position: "top", width: "compact", floating: true, marks: "line" } });
        compare(got.moods.night.text, "#FFEEDD");
        verify(got.strip.top && got.strip.compact && got.strip.floating);
        compare(got.strip.marks, "line");
        compare(read({}).strip.marks, "color");
    }
    function test_apps() {
        compare(read({}).strip.apps, null);
        compare(read({ strip: { apps: [] } }).strip.apps.length, 0);
        compare(read({ strip: { apps: ["org.kde.dolphin.desktop", "../x.desktop", "a b.desktop", 3, "x"] } }).strip.apps.join(), "org.kde.dolphin.desktop");
    }
    // The night sky is painted anew only with all three of its colours: with fewer it stays the one of Hale.
    function test_sky_data() {
        const all = { top: "#102030", middle: "#405060", bottom: "#203040" };
        return [
            { tag: "all", sky: all, tint: true }, { tag: "none", sky: { haze: "#112233" }, tint: false },
            { tag: "one is missing", sky: { top: all.top, bottom: all.bottom }, tint: false },
            { tag: "one is broken", sky: { top: all.top, middle: "url(x)", bottom: all.bottom }, tint: false }
        ];
    }
    function test_sky(row) {
        const tint = read({ sky: { night: row.sky } }).nightTint;
        compare(tint !== null, row.tint);
        if (row.tint) {
            compare(tint.middle, "#405060");
            verify(tint.haze !== undefined);
        }
    }
    function test_alpha() {
        // look.json writes the alpha last, Qt reads it first
        compare(read({ moods: { night: { hairline: "#FFFFFF1F" } } }).moods.night.hairline, "#1FFFFFFF");
    }
    function test_dense() {
        const share = Hale.Design.dense("#FFFFFF", "#101216");
        verify(share > 0.35 && share < 1);
        compare(Hale.Design.dense("#808080", "#808080"), 1);
    }

    function test_appsStep() {
        const step = Hale.Design.appsStep, own = ["preferred://browser", "applications:a.desktop"];
        compare(step(null, own, "", []), null);
        const first = step(["x.desktop"], own, "", []);
        compare(first.now.join(), "applications:x.desktop");
        compare(first.own.join(), own.join());
        // the same design at the next login
        compare(step(["x.desktop"], first.now, first.applied, first.own), null);
        // another design does not take the first one for the person's own
        const second = step([], first.now, first.applied, first.own);
        compare(second.now.length, 0);
        compare(second.own.join(), own.join());
        // an empty line is a wish as well
        compare(step([], [], second.applied, second.own), null);
        // back to the default
        const back = step(null, second.now, second.applied, second.own);
        compare(back.now.join(), own.join());
        compare(back.applied, "");
        // what was changed meanwhile stays
        compare(step(null, ["applications:mine.desktop"], first.applied, first.own).now.join(), "applications:mine.desktop");
    }
}
