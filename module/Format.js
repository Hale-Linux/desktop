// Small decisions that are easier to test outside of a window.
.pragma library

// Midnight before the given time, in the person's own time zone.
function dayOf(ms) {
    const d = new Date(ms);
    return new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
}

// How many calendar days lie between two times. Counted by date, so a day of 23 or 25 hours is one.
function daysBetween(from, to) {
    const a = new Date(from), b = new Date(to);
    return Math.round((Date.UTC(b.getFullYear(), b.getMonth(), b.getDate())
        - Date.UTC(a.getFullYear(), a.getMonth(), a.getDate())) / 86400000);
}

// The month as rows of seven dates, beginning with the week the locale starts on (0: Sunday).
function weeks(year, month, firstDay) {
    const first = new Date(year, month, 1);
    const lead = (first.getDay() - firstDay + 7) % 7;
    const length = new Date(year, month + 1, 0).getDate();
    const rows = [];
    for (let day = 1 - lead; day <= length; day += 7) {
        const row = [];
        for (let i = 0; i < 7; ++i) {
            const date = day + i;
            row.push(date >= 1 && date <= length ? date : 0);
        }
        rows.push(row);
    }
    return rows;
}

// Day and month in the order the locale writes them, from its long date format.
function dayMonthPattern(longFormat) {
    const plain = String(longFormat).replace(/'[^']*'/g, "").replace(/dddd?/g, "");
    const day = plain.indexOf("d"), month = plain.indexOf("M");
    return day >= 0 && month >= 0 && month < day ? "MMMM d" : "d MMMM";
}

// The same with the name of the day, which some locales write first.
function dayPattern(longFormat) {
    const pattern = dayMonthPattern(longFormat);
    return /^\s*dddd/.test(String(longFormat)) ? "dddd, " + pattern : pattern + " dddd";
}

function words(text) {
    const trimmed = String(text).trim();
    return trimmed === "" ? 0 : trimmed.split(/\s+/).length;
}

// A sentence is meant for Memo: three words or more, or a question.
function isSentence(text) {
    const trimmed = String(text).trim();
    return words(trimmed) >= 3 || (trimmed.length > 1 && trimmed.endsWith("?"));
}

// Lower case for comparing. I and İ both become i: people type ı and i for each other.
function fold(text) {
    return String(text).replace(/[Iİı]/g, "i").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").trim();
}

// Whether what was typed is the beginning of an application's name, or of a word in it.
function namesApplication(typed, name) {
    const a = fold(typed), b = fold(name);
    return a !== "" && (b.startsWith(a) || b.includes(" " + a));
}

// The row that Enter opens before anybody touched the arrow keys. `first` is the name of the best
// result when that is an application, "" otherwise; the row for Memo comes after `count` results.
function firstMark(typed, count, first) {
    if (count <= 0) {
        return 0;
    }
    if (first !== "" && namesApplication(typed, first)) {
        return 0;
    }
    return isSentence(typed) ? count : 0;
}

// What KWin tells about itself, see its supportInformation().
function drawnByProcessor(information) {
    return /^OpenGL renderer string:.*(llvmpipe|softpipe|swrast|software rasterizer)/im.test(String(information));
}

function isSafeLink(link) {
    return /^(https?:\/\/|mailto:)/i.test(String(link));
}

// How much room a list that is being searched gets: what it needs, but never less than it had
// (`taken`) before the search has settled, and never more than there is.
function room(taken, needed, most, settled) {
    const wanted = Math.min(needed, most);
    return settled ? wanted : Math.min(most, Math.max(taken, wanted));
}

// JSON from the session, or `otherwise` when it is not what was promised.
function parse(text, otherwise) {
    try {
        const value = JSON.parse(text);
        return value === null || typeof value !== typeof otherwise || Array.isArray(value) !== Array.isArray(otherwise)
            ? otherwise : value;
    } catch (e) {
        return otherwise;
    }
}

// Where an arrow key goes from the box `from`, all boxes being {x, y, width, height}: the nearest row
// in that direction and in it the nearest place; at the end of a row on to the next one. -1 for
// nowhere. dx and dy are -1, 0 or 1.
function nearest(boxes, from, dx, dy) {
    const middle = box => box.y + box.height / 2;
    const pick = (wanted, cost) => boxes.reduce((best, box, i) =>
        wanted(box) && (best < 0 || cost(box) < cost(boxes[best])) ? i : best, -1);
    const sameRow = box => Math.abs(middle(box) - middle(from)) < Math.min(box.height, from.height) / 2;
    if (dy !== 0) {
        const way = box => (middle(box) - middle(from)) * dy;
        const first = pick(box => !sameRow(box) && way(box) > 0, way);
        if (first < 0) {
            return -1;
        }
        const row = way(boxes[first]) + Math.min(boxes[first].height, from.height) / 2;
        return pick(box => !sameRow(box) && way(box) > 0 && way(box) < row, box => Math.abs(box.x - from.x));
    }
    const along = pick(box => sameRow(box) && (box.x - from.x) * dx > 0, box => (box.x - from.x) * dx);
    if (along >= 0) {
        return along;
    }
    const next = nearest(boxes, from, 0, dx);
    if (next < 0) {
        return -1;
    }
    const row = boxes[next];
    return pick(box => Math.abs(middle(box) - middle(row)) < box.height / 2, box => box.x * dx);
}

// The time on the strip. `kind` is "24h", "12h" or "" for the way of the locale.
function clock(now, kind, withDate, locale) {
    const pattern = kind === "24h" ? "HH:mm" : kind === "12h" ? "h:mm AP" : locale.timeFormat(1);
    const time = locale.toString(now, pattern);
    if (!withDate) {
        return time;
    }
    const order = dayMonthPattern(locale.dateFormat(0));
    return time + "   " + locale.toString(now, order.startsWith("d") ? "d MMM ddd" : "ddd, MMM d");
}

// "devam" or "continue" in front of a question asks for the last chat: "" for neither, "alone" when
// nothing follows, otherwise "with".
function onward(text) {
    const found = /^\s*(devam|continue)([\s,:]+|$)([\s\S]*)$/i.exec(String(text));
    return !found ? "" : found[3].trim() === "" ? "alone" : "with";
}

// The path of a picture on this computer that Memo can look at, "" for everything else.
function picturePath(address) {
    const text = String(address);
    if (!text.startsWith("file:///") || !/\.(png|jpe?g|webp)$/i.test(text)) {
        return "";
    }
    try {
        return decodeURIComponent(text.slice(7));
    } catch (error) {
        return "";
    }
}

// When something was, as short as possible: the time of today, "yesterday", or the date.
function ago(ms, now, locale, yesterday) {
    if (!(ms > 0)) {
        return "";
    }
    const days = daysBetween(ms, now), date = new Date(ms);
    return days <= 0 ? locale.toString(date, locale.timeFormat(1)) : days === 1 ? yesterday
        : locale.toString(date, (dayMonthPattern(locale.dateFormat(0)).startsWith("d") ? "d MMM" : "MMM d")
            + (date.getFullYear() === new Date(now).getFullYear() ? "" : " yyyy"));
}
