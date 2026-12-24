// Where a widget stands. x and y count from the edges that the anchor names into the screen, and from the
// middle where it names none.
.pragma library

// What the strip leaves of the screen.
function area(width, height, strip) {
    const room = strip.height + (strip.floating ? 8 : 0);
    return { left: 0, top: strip.top ? room : 0, width: width, height: height - room };
}

const has = (anchor, side) => anchor.split("-").includes(side);
const kept = (value, most) => Math.max(0, Math.min(Math.max(0, most), value));

function rect(placed, area) {
    const width = Math.min(placed.width, area.width), height = Math.min(placed.height, area.height);
    const along = (from, to, offset, room, size) => from ? offset : to ? room - size - offset : (room - size) / 2 + offset;
    return {
        x: Math.round(area.left + kept(along(has(placed.anchor, "left"), has(placed.anchor, "right"), placed.x, area.width, width), area.width - width)),
        y: Math.round(area.top + kept(along(has(placed.anchor, "top"), has(placed.anchor, "bottom"), placed.y, area.height, height), area.height - height)),
        width: width,
        height: height
    };
}

// The other way: the anchor nearest to where somebody put it, so that it stays there on another screen.
function anchored(rect, area) {
    const x = kept(rect.x - area.left, area.width - rect.width), y = kept(rect.y - area.top, area.height - rect.height);
    const third = (at, size, room) => { const middle = (at + size / 2) / room; return middle < 1 / 3 ? 0 : middle > 2 / 3 ? 2 : 1; };
    const column = third(x, rect.width, area.width), row = third(y, rect.height, area.height);
    const name = [["top", "", "bottom"][row], ["left", "", "right"][column]].filter(part => part).join("-") || "center";
    const from = (at, size, room, which) => Math.round(which === 0 ? at : which === 2 ? room - size - at : at - (room - size) / 2);
    return { anchor: name, x: from(x, rect.width, area.width, column), y: from(y, rect.height, area.height, row),
        width: Math.round(rect.width), height: Math.round(rect.height) };
}

// A new size for something held at its lower right corner.
function resized(rect, by, least, area) {
    return { x: rect.x, y: rect.y,
        width: Math.max(least.width, Math.min(area.left + area.width - rect.x, Math.round(rect.width + by.x))),
        height: Math.max(least.height, Math.min(area.top + area.height - rect.y, Math.round(rect.height + by.y))) };
}
