import QtQuick
import QtTest
import "../../build/root/share/hale/widgets/frame/Design.js" as Design
import "../../build/root/share/hale/widgets/frame/Form.js" as Form
import "../../build/root/share/hale/widgets/frame/Place.js" as Place

TestCase {
    name: "Widgets"

    readonly property var strip: ({ height: 56, top: false, floating: false })

    function test_place_data() {
        return [
            { tag: "corner", placed: { anchor: "top-right", x: 24, y: 24, width: 260, height: 130 }, x: 1636, y: 24 },
            { tag: "above the strip", placed: { anchor: "bottom-left", x: 0, y: 0, width: 100, height: 100 }, x: 0, y: 924 },
            { tag: "middle", placed: { anchor: "center", x: -10, y: 20, width: 200, height: 100 }, x: 850, y: 482 },
            { tag: "edge", placed: { anchor: "left", x: 5, y: 0, width: 200, height: 24 }, x: 5, y: 500 },
            { tag: "outside", placed: { anchor: "top-left", x: 9000, y: -400, width: 200, height: 100 }, x: 1720, y: 0 },
            { tag: "larger than the screen", placed: { anchor: "top-left", x: 0, y: 0, width: 5000, height: 5000 }, x: 0, y: 0, width: 1920, height: 1024 }
        ];
    }
    function test_place(data) {
        const rect = Place.rect(data.placed, Place.area(1920, 1080, strip));
        compare(rect.x, data.x);
        compare(rect.y, data.y);
        compare(rect.width, data.width ?? data.placed.width);
        compare(rect.height, data.height ?? data.placed.height);
    }
    function test_thereAndBack() {
        const area = Place.area(1920, 1080, { height: 56, top: true, floating: true });
        compare(area.top, 64);
        for (const x of [0, 13, 600, 861, 1300, 1720]) {
            for (const y of [64, 90, 512, 700, 980]) {
                const rect = { x: x, y: y, width: 200, height: 100 };
                const back = Place.rect(Place.anchored(rect, area), area);
                verify(Math.abs(back.x - x) <= 1 && Math.abs(back.y - y) <= 1, x + "," + y + " became " + back.x + "," + back.y);
            }
        }
        compare(Place.anchored({ x: 1700, y: 70, width: 200, height: 100 }, area).anchor, "top-right");
        compare(Place.anchored({ x: 860, y: 520, width: 200, height: 100 }, area).anchor, "center");
        compare(Place.anchored({ x: 0, y: 520, width: 200, height: 100 }, area).anchor, "left");
    }
    function test_resized() {
        const area = Place.area(1000, 756, strip), rect = { x: 700, y: 600, width: 200, height: 80 };
        compare(Place.resized(rect, { x: 900, y: 900 }, { width: 40, height: 24 }, area).width, 300);
        compare(Place.resized(rect, { x: 900, y: 900 }, { width: 40, height: 24 }, area).height, 100);
        compare(Place.resized(rect, { x: -900, y: -900 }, { width: 140, height: 70 }, area).width, 140);
    }
    function test_form() {
        const own = Design.read("");
        const plain = Form.read(undefined, own, false);
        compare(plain.corners, [own.radius, own.radius, own.radius, own.radius]);
        compare(plain.colors, [own.moods.night.sheet, own.moods.night.sheet]);
        compare(plain.shadow.size, 0);
        const form = Form.read({ corners: [0, 20, 900, "x"], ground: { night: "#112233", day: "#FFFFFF80" }, opacity: 7, border: { width: 99 },
            gradient: { angle: 90, colors: { night: ["#000000", "#FFFFFF"], day: ["red", "#FFFFFF"] } }, shadow: { size: 24, x: 4, y: -8 } }, own, false);
        compare(form.corners, [0, 20, 64, own.radius]);
        compare(form.colors, ["#000000", "#FFFFFF"]);
        compare(form.opacity, 1);
        compare(form.border.width, 12);
        compare(Form.reach(form.shadow), 32);
        compare(Form.read({ ground: { day: "#FFFFFF80" }, gradient: { colors: { day: ["red", "#FFFFFF"] } } }, own, true).colors[0], "#80FFFFFF");
        compare(Form.read("nonsense", own, true).colors[0], own.moods.day.sheet);
    }
    function test_gradientLine() {
        const down = Form.line(180, 100, 50), right = Form.line(90, 100, 50);
        fuzzyCompare(down.y1, 0, 0.01);
        fuzzyCompare(down.y2, 50, 0.01);
        fuzzyCompare(down.x1, 50, 0.01);
        fuzzyCompare(right.x1, 0, 0.01);
        fuzzyCompare(right.x2, 100, 0.01);
    }
    function test_ink() {
        const own = Design.read("");
        compare(Form.look({}, own, false).text, own.moods.night.text);
        const look = Form.look({ ink: { night: { text: "#101010", accent: "blue" } }, outline: { night: true } }, own, false);
        compare(look.text, "#101010");
        compare(look.accent, own.moods.night.accent);
        verify(look.outline);
        compare(look.outlineColor, "#FFFFFF");
    }
    function test_mistake() {
        const found = Form.mistake("file:///widgets/ab/main.qml:4:23: Expected token `;'\n");
        compare(found.file, "main.qml");
        compare(found.line, 4);
        compare(found.text, "Expected token `;'");
        // the last line of several is where it comes from
        compare(Form.mistake("file:///widgets/ab/main.qml:9 Type Part unavailable\nfile:///widgets/ab/Part.qml:2 X is not a type").file, "Part.qml");
        compare(Form.mistake("").line, 0);
    }

    // A widget comes to its place through a model, and Qt makes lists of its own from those in it.
    Instantiator {
        id: through
        model: [{ form: { corners: [28, 6, 28, 6], gradient: { angle: 90, colors: { night: ["#112233", "#445566"], day: ["#FFFFFF", "#EEEEEE"] } } } }]
        delegate: QtObject {
            required property var modelData
        }
    }
    function test_formThroughModel(): void {
        const form = Form.read(through.objectAt(0).modelData.form, Design.read("{}"), false);
        compare(form.corners, [28, 6, 28, 6]);
        compare(form.colors.length, 2);
        verify(!Qt.colorEqual(form.colors[0], form.colors[1]));
    }
}
