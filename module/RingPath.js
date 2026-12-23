// The outlines of the ring, one per state, for a box of size x size and a line of the given width.
// The form carries the meaning, so the angles come from the design tokens and from nowhere else.
.pragma library
.import "Tokens.js" as Tokens

function point(cx, cy, r, degrees) {
    const a = degrees * Math.PI / 180;
    return [cx + r * Math.cos(a), cy + r * Math.sin(a)];
}

function join(p) {
    return p[0].toFixed(3) + " " + p[1].toFixed(3);
}

function arc(r, large, to) {
    return "A" + r.toFixed(3) + " " + r.toFixed(3) + " 0 " + (large ? 1 : 0) + " 1 " + join(to);
}

// At rest: closed. Two half circles, because one arc cannot end where it starts.
function closed(size, stroke) {
    const c = size / 2, r = c - stroke / 2;
    return "M" + join([c - r, c]) + arc(r, false, [c + r, c]) + arc(r, false, [c - r, c]) + "Z";
}

// Waiting: one clean opening of `gap` degrees that faces up and to the right.
function open(size, stroke, gap) {
    if (gap <= 0) {
        return closed(size, stroke);
    }
    const c = size / 2, r = c - stroke / 2, at = Tokens.ring.openAt;
    return "M" + join(point(c, c, r, at + gap / 2)) + arc(r, true, point(c, c, r, at - gap / 2));
}

// Working: a part of the ring whose weight grows inward, the outer edge stays a true circle.
// It ends in a round head at `openAt`; turning the whole shape makes it travel.
function heavy(size, stroke) {
    const c = size / 2, steps = 40, outer = [], inner = [];
    const thin = stroke * 0.9;
    const thick = stroke * (size < 26 ? 3 : Tokens.ring.workingWeight);
    const width = t => thin + (thick - thin) * Math.pow(t, 1.15);
    const head = width(1) / 2;
    const back = head / (c - head) * 180 / Math.PI;
    for (let i = 0; i <= steps; ++i) {
        const t = i / steps, a = Tokens.ring.openAt - back - Tokens.ring.workingArc * (1 - t);
        outer.push(join(point(c, c, c, a)));
        inner.push(join(point(c, c, c - width(t), a)));
    }
    return "M" + outer.join("L") + "A" + head.toFixed(3) + " " + head.toFixed(3) + " 0 0 1 " + inner[steps]
        + "L" + inner.reverse().join("L") + "Z";
}

// Failed: cut across, the halves slipped past each other. They reach a little beyond the box.
function broken(size, stroke) {
    const c = size / 2, cut = Tokens.ring.brokenAngle;
    const r = c - stroke / 2 - 0.075 * size;
    const slip = point(0, 0, Tokens.ring.brokenSlip * size, cut);
    const apart = point(0, 0, Tokens.ring.brokenApart * size, cut + 90);
    const half = (from, sign) => {
        const x = c + sign * (slip[0] + apart[0]), y = c + sign * (slip[1] + apart[1]);
        return "M" + join(point(x, y, r, from)) + arc(r, false, point(x, y, r, from + 180));
    };
    return half(cut, 1) + half(cut + 180, -1);
}

function outline(phase, size, stroke, gap) {
    return phase === "failed" ? broken(size, stroke) : open(size, stroke, gap);
}
