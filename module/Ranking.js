// The order of what the search found.
//
// Plasma asks many sources at once and forgives a wrong letter, so "ses" (sound) also brings
// everything with "Sistem" in its name, and first. Here the rows are put in the order a person
// expects: what is called like that, what begins like that, what does that, and only when there is
// nothing better what merely looks similar.
.pragma library
.import "Format.js" as Format

// found by a word that is not shown, found because it looks similar, and found although nothing in
// it does
const KEYWORD = 6, LIKENESS = 7, CHANCE = 12;

// "Wi-Fi ve Ağ" is found by "wifi" and by "wi fi"
function plain(text) {
    return Format.fold(text).replace(/[-'’.]/g, "").replace(/[\s_,;:()|"„“”/–—·]+/g, " ").trim();
}

function hasWord(text, start) {
    return (" " + text).includes(" " + start);
}

// Whether a part of `text` is `typed` but for one letter: wrong, missing or too much. The part begins
// a word, unless it may begin `anywhere`.
function near(typed, text, anywhere) {
    const n = typed.length;
    if (n < 3) {
        return false;
    }
    // the last row of the edit distance against every end in text
    let row = Array.from({ length: n + 1 }, (_, i) => i);
    for (const letter of text) {
        const next = [anywhere === true || letter === " " ? 0 : n];
        for (let i = 1; i <= n; ++i) {
            next.push(Math.min(next[i - 1] + 1, row[i] + 1, row[i - 1] + (typed[i - 1] === letter ? 0 : 1)));
        }
        if (next[n] <= 1) {
            return true;
        }
        row = next;
    }
    return false;
}

// What an application is, "Web Tarayıcı", or "" when its detail is a whole sentence about it.
function kindOf(row) {
    const kind = row.app && !row.deed ? plain(row.detail) : "";
    return kind.split(" ").length <= 4 ? kind : "";
}

// What people type who want to change how everything looks, or want the look of Hale back.
const lookWords = ["gorunum", "tema", "varsayilan", "tasarim", "look", "theme", "default", "design", "appearance"];

// How well that is meant, 0.9 for one of these words, 2.5 for the beginning of one, or null.
function looks(typed) {
    const word = plain(typed);
    if (lookWords.some(one => word.startsWith(one) && word.length <= one.length + 3 && !word.includes(" "))) {
        return 0.9;
    }
    return word.length >= 3 && lookWords.some(one => one.startsWith(word)) ? 2.5 : null;
}

// 0 is best. A row is { title, detail, app, sum, deed, bare, own }: `sum` is a result of the
// calculator, `deed` something an application can do, `bare` a row without an address (switches and
// system information), `own` a folder of the person. Among equals applications and own folders come
// first, then applications by what they are, then settings and files.
function fit(row, typed) {
    if (row.sum) {
        return 0;
    }
    if (row.look) {
        return looks(typed) ?? CHANCE;
    }
    const words = plain(typed), name = plain(row.title), more = plain(row.detail), kind = kindOf(row);
    const later = row.deed ? 3.5 : row.bare ? 0.5 : 0;
    const other = later || (row.app || row.own ? 0 : 0.4);
    if (name === words) {
        return 1 + later;
    }
    if (kind === words) {
        return 1.2;
    }
    if (name.startsWith(words)) {
        return 2 + other;
    }
    if (kind.startsWith(words)) {
        return 2.2;
    }
    const every = text => words.split(" ").every(word => hasWord(text, word));
    if (every(name)) {
        return 3 + other;
    }
    if (every(kind)) {
        return 3.2;
    }
    if (name.replace(/ /g, "").includes(words.replace(/ /g, ""))) {
        return 4 + later;
    }
    if (words.split(" ").every(word => hasWord(more, word) || hasWord(name, word))) {
        return 5 + (row.deed ? 1 : later);
    }
    if (near(words, name) || near(words, more)) {
        return LIKENESS + later;
    }
    // "kira" (rent) is in the middle of "Ekran", but for one letter: Enter must not open that
    return near(words, name, true) || near(words, more, true) ? CHANCE : KEYWORD + (later > 0 ? 0.5 : 0);
}

// Where to look for what is not on this computer, or null. Hale leads apt://NAME to the software
// store, which opens with the search already done (repository terminal). Such an address takes a
// plain name only.
function store(typed, title, group) {
    const name = typed.trim().toLowerCase();
    return /^(?=.*[a-z])[a-z0-9][a-z0-9-]*[a-z0-9]$/.test(name)
        ? { title: title, detail: "", group: group, icon: "plasmadiscover", app: "applications:org.kde.discover.desktop",
            url: "apt://" + name, sum: false, deed: false, bare: false, own: false, store: true, source: null }
        : null;
}

// The rows to show, those of one group together, at most `most`. Rows that fit equally well keep
// the order they came in.
function order(rows, typed, most) {
    const seen = new Set();
    let found = rows.map(row => ({ row: row, fit: fit(row, typed) })).filter(one => one.fit < CHANCE).filter(one => {
        const key = one.row.url || one.row.group + "\n" + one.row.title + "\n" + one.row.detail;
        return !seen.has(key) && seen.add(key);
    });
    // Beside a name that fits, a reminder of two such rows is enough.
    const good = found.filter(one => one.fit < KEYWORD), fair = found.filter(one => one.fit >= KEYWORD && one.fit < LIKENESS);
    if (good.length + fair.length > 0) {
        found = good.concat(good.length > 0 ? fair.slice(0, 2) : fair);
    }
    const groups = new Map();
    for (const one of found) {
        const group = groups.get(one.row.group) ?? { best: one.fit, rows: [] };
        group.best = Math.min(group.best, one.fit);
        group.rows.push(one);
        groups.set(one.row.group, group);
    }
    const all = [...groups.values()].sort((a, b) => a.best - b.best);
    // First a share for everybody, then the room that is left goes to the best.
    let room = most;
    const share = all.length > 1 ? Math.ceil(most / 2) : most;
    for (const group of all) {
        group.rows.sort((a, b) => a.fit - b.fit);
        group.take = Math.min(group.rows.length, share, room);
        room -= group.take;
    }
    for (const group of all) {
        const extra = Math.min(group.rows.length - group.take, room);
        group.take += extra;
        room -= extra;
    }
    return all.reduce((shown, group) => shown.concat(group.rows.slice(0, group.take).map(one => one.row)), []);
}
