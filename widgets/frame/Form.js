// The form of a widget, as look.json has it, once more held against its limits, and the colours a widget
// is given to draw with.
.pragma library
.import "Design.js" as Design

const colorOf = (pair, day, otherwise) => {
    const value = Design.object(pair)[day ? "day" : "night"];
    return Design.isColor(value) ? Design.forQt(value) : otherwise;
};

// A list that came through a property of QML is one of Qt's own, which Array.isArray does not know.
const list = value => value !== null && typeof value === "object" && typeof value.length === "number" ? Array.from(value) : [];

function read(given, design, day) {
    const form = Design.object(given), mood = day ? design.moods.day : design.moods.night;
    const given4 = list(form.corners), corners = given4.length === 4 ? given4 : [0, 0, 0, 0].map(() => design.radius);
    const gradient = Design.object(form.gradient), border = Design.object(form.border), shadow = Design.object(form.shadow);
    const stops = list(Design.object(gradient.colors)[day ? "day" : "night"]);
    const ground = colorOf(form.ground, day, mood.sheet);
    return {
        corners: corners.map(v => Design.number(v, 0, 64, design.radius)),
        colors: stops.length >= 2 && stops.length <= 4 && stops.every(Design.isColor) ? stops.map(Design.forQt) : [ground, ground],
        angle: Design.number(gradient.angle, 0, 360, 180),
        opacity: Design.number(form.opacity, 0, 1, 1),
        border: { width: Design.number(border.width, 0, 12, 1), color: colorOf(border.color, day, mood.hairline) },
        shadow: { size: Design.number(shadow.size, 0, 64, 0), x: Design.number(shadow.x, -64, 64, 0), y: Design.number(shadow.y, -64, 64, 0),
            color: colorOf(shadow.color, day, "#000000"), opacity: Design.number(shadow.opacity, 0, 1, 0.3) },
        outline: Design.object(form.outline)[day ? "day" : "night"] === true
    };
}

// The line of a gradient through a rectangle: 180 runs from top to bottom, 90 from left to right.
function line(angle, width, height) {
    const turn = angle * Math.PI / 180, x = Math.sin(turn), y = -Math.cos(turn);
    const half = (Math.abs(x) * width + Math.abs(y) * height) / 2;
    return { x1: width / 2 - x * half, y1: height / 2 - y * half, x2: width / 2 + x * half, y2: height / 2 + y * half };
}

// How much room around the widget its shadow needs.
function reach(shadow) {
    return shadow.size > 0 && shadow.opacity > 0 ? Math.ceil(shadow.size + Math.max(Math.abs(shadow.x), Math.abs(shadow.y))) : 0;
}

// What a widget finds under hale.look.
function look(given, design, day) {
    const mood = day ? design.moods.day : design.moods.night, form = Design.object(given);
    const ink = Design.object(Design.object(form.ink)[day ? "day" : "night"]);
    const own = name => Design.isColor(ink[name]) ? Design.forQt(ink[name]) : mood[name];
    return {
        day: day, text: own("text"), text2: own("text2"), text3: own("text3"), accent: own("accent"),
        // words need an outline where nobody knows what lies behind them
        outline: Design.object(form.outline)[day ? "day" : "night"] === true,
        outlineColor: Design.light(own("text").slice(-6).padStart(7, "#")) > 0.18 ? "#000000" : "#FFFFFF",
        sheet: mood.sheet, raised: mood.raised, hover: mood.hover, ring: mood.ring, red: mood.red, green: mood.green,
        hairline: mood.hairline, border: mood.border, block: mood.action, blockInk: mood.onAction,
        headingFont: design.fonts.heading, textFont: design.fonts.text, monoFont: design.fonts.mono,
        scale: design.scale, radius: design.radius, quick: design.motion.quick, normal: design.motion.normal, slow: design.motion.slow
    };
}

// "file:///widgets/HASH/main.qml:12:5: Expected token" for the assistant that repairs it
function mistake(text) {
    const lines = String(text).split("\n").filter(line => line.trim());
    const found = lines.map(line => /([\w.-]+):(\d+)(?::\d+)?:? (.*)$/.exec(line)).filter(Boolean);
    const last = found[found.length - 1];
    return last ? { file: last[1], line: Number(last[2]), text: last[3] } : { file: "", line: 0, text: (lines[0] ?? "It cannot be loaded.").slice(0, 400) };
}
