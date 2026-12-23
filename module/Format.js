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

// Answers may come from the network. Pictures would be fetched without asking and HTML could draw
// anything, so both lose their meaning; headings would be larger than the page they are on.
function safeMarkdown(text) {
    let inCode = false;
    return String(text).split("\n").map(line => {
        if (/^\s*(```|~~~)/.test(line)) {
            inCode = !inCode;
            return line;
        }
        if (inCode) {
            return line;
        }
        return line
            .replace(/!\[([^\]]*)\]\([^)]*\)/g, "$1")
            .replace(/!\[([^\]]*)\]\[[^\]]*\]/g, "$1")
            .replace(/</g, "&lt;")
            .replace(/^\s{0,3}#{1,6}\s+(.*?)\s*#*\s*$/, "**$1**");
    }).join("\n");
}

function isSafeLink(link) {
    return /^(https?:\/\/|mailto:)/i.test(String(link));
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
