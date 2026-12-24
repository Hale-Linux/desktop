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
    function test_dense() {
        const share = Hale.Design.dense("#FFFFFF", "#101216");
        verify(share > 0.35 && share < 1);
        compare(Hale.Design.dense("#808080", "#808080"), 1);
    }
}
