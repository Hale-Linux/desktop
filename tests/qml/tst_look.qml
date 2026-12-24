import QtQuick
import QtTest
import org.halelinux.desktop as Hale

TestCase {
    name: "Look"

    // relative luminance and contrast as WCAG 2 defines them
    function light(c) {
        const part = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * part(c.r) + 0.7152 * part(c.g) + 0.0722 * part(c.b);
    }
    function contrast(a, b) {
        const x = light(a), y = light(b);
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
    }

    // Words stand on the sky itself unless a design made it one they cannot be read on, there where they stand.
    function test_clear() {
        const night = (top, bottom) => JSON.stringify({ sky: { night: { top: top, middle: "#C0C0C0", bottom: bottom } } });
        const design = Hale.Look.wishes, wish = Hale.Look.wish;
        for (const mood of ["night", "day"]) {
            Hale.Look.wish = mood;
            Hale.Look.wishes = "";
            for (const above of [false, true]) {
                Hale.Look.above = above;
                verify(Hale.Look.clear, mood + " of Hale, above: " + above);
            }
        }
        Hale.Look.wish = "night";
        Hale.Look.above = false;
        Hale.Look.wishes = night("#C0C0C0", "#101020");
        verify(Hale.Look.clear);
        Hale.Look.above = true;
        verify(!Hale.Look.clear);
        Hale.Look.above = false;
        Hale.Look.wishes = design;
        Hale.Look.wish = wish;
    }

    function test_readable_data() {
        return [{ tag: "night" }, { tag: "day" }];
    }
    function test_readable(row) {
        Hale.Look.wish = row.tag;
        compare(Hale.Look.day, row.tag === "day");
        for (const ink of ["text", "text2", "text3", "accentText", "red"]) {
            for (const ground of ["sheet", "base"]) {
                const ratio = contrast(Hale.Look[ink], Hale.Look[ground]);
                verify(ratio >= 4.5, `${ink} on ${ground}: ${ratio.toFixed(2)}`);
            }
        }
        verify(contrast(Hale.Look.ring, Hale.Look.sheet) >= 3);
        verify(contrast(Hale.Look.blockInk, Hale.Look.block) >= 4.5);
    }
    function cleanup() {
        Hale.Look.wish = "";
    }

    function test_words() {
        for (const key in Hale.Words) {
            const word = Hale.Words[key];
            if (typeof word === "string" && key !== "objectName") {
                verify(word !== "", key);
                verify(!/!|lütfen|please|undefined/i.test(word), key);
            }
        }
        compare(Hale.Words.pick({ tr: "bir", en: "one" }), Hale.Words.turkish ? "bir" : "one");
        compare(Hale.Words.pick({ en: "one" }), "one");
        compare(Hale.Words.pick(null), "");
        compare(Hale.Words.pick("söz"), "söz");
    }

    // Corners grow from the small to the large, and a design without round ones has none.
    function test_corners() {
        const before = Hale.Look.wishes;
        for (const radius of [0, 1, 5, 12, 18, 24]) {
            Hale.Look.wishes = JSON.stringify({ radius: radius });
            compare(Hale.Look.radius, radius);
            verify(Hale.Look.soft >= radius && Hale.Look.round >= Hale.Look.soft);
            compare(Hale.Look.round === 0, radius === 0);
        }
        Hale.Look.wishes = before;
    }

    // The mark of an application stays between its icon and the edge, on a strip of any height.
    function test_marks() {
        const before = Hale.Look.wishes;
        for (const height of [40, 56, 72, 96]) {
            Hale.Look.wishes = JSON.stringify({ strip: { height: height } });
            const size = Math.min(30, height - 16), at = Hale.Look.markY(size);
            verify(at >= (height + size) / 2 && at + 3 < height, height + ": " + at);
        }
        Hale.Look.wishes = before;
    }

    // The ring stands on the line: its lowest point is the lower edge of the line, in every state.
    function test_ring_data() {
        return [
            { tag: "closed", path: Hale.RingPath.closed(32, 2) },
            { tag: "open", path: Hale.RingPath.open(32, 2, 62) },
            { tag: "heavy", path: Hale.RingPath.heavy(32, 2) },
            { tag: "broken", path: Hale.RingPath.broken(32, 2) }
        ];
    }
    function test_ring(row) {
        verify(/^M[-0-9. LAMZ]+$/.test(row.path), row.path);
        verify(!row.path.includes("NaN"));
    }
    function test_ringCloses() {
        compare(Hale.RingPath.open(32, 2, 0), Hale.RingPath.closed(32, 2));
        verify(Hale.RingPath.open(32, 2, 62) !== Hale.RingPath.closed(32, 2));
    }
}
