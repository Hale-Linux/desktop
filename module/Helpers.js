// The assistants a person can talk to, from the property Assistants. Memo is always there and always
// first, whatever arrives, and exactly one is the main one.
.pragma library

const companies = {
    "claude-code": "Anthropic", claude: "Anthropic", codex: "OpenAI", chatgpt: "OpenAI",
    gemini: "Google", "gemini-cli": "Google", antigravity: "Google", copilot: "GitHub", grok: "xAI", kimi: "Moonshot AI"
};

function read(json) {
    let given = [];
    try {
        given = JSON.parse(json || "[]");
    } catch (error) {
        given = [];
    }
    const called = one => typeof one.name === "string" ? one.name.replace(/[\x00-\x1f]/g, " ").trim().slice(0, 40) : "";
    const all = [{ id: "memo", name: "Memo", state: "ready", main: false }];
    for (const one of Array.isArray(given) ? given : []) {
        if (one === null || typeof one !== "object" || typeof one.id !== "string" || !/^[a-z0-9][a-z0-9._-]{0,63}$/.test(one.id)) {
            continue;
        }
        if (one.id === "memo") {
            all[0].name = called(one) || "Memo";
            all[0].main = one.main === true;
            all[0].state = one.state === "sign-in" ? "sign-in" : "ready";
        } else if (!all.some(other => other.id === one.id) && all.length < 24) {
            all.push({ id: one.id, name: called(one) || one.id, state: ["ready", "sign-in", "missing"].includes(one.state) ? one.state : "missing", main: one.main === true });
        }
    }
    const main = Math.max(0, all.findIndex(one => one.main));
    all.forEach((one, i) => one.main = i === main);
    return all;
}

// Memo can think with another assistant itself. It is called "Memo (Claude)" then, and the service lists
// its chats as those of Claude: to whoever writes, the two are one.
function through(all) {
    return all.find(one => one.id !== "memo" && all[0].name === "Memo (" + one.name + ")")?.id ?? "";
}
function same(all, a, b) {
    const other = through(all), who = id => id === "memo" && other !== "" ? other : id;
    return who(a) === who(b);
}
// Whose a listed chat is: `known` when that says the same, else Memo, unless the other is the main one.
function owner(all, id, known) {
    if (known !== "" && same(all, id, known)) {
        return known;
    }
    return id !== "memo" && id === through(all) && !all.some(one => one.id === id && one.main) ? "memo" : id;
}

// Whether Memo has a place to install it or to sign in. The main one stays in the list as missing when
// Memo no longer offers it, and nothing in the list tells the two apart, so nobody is sent there in vain.
function preparable(one) {
    return one.state === "sign-in" || one.state === "missing" && !one.main;
}

// An assistant that is gone from the list still has its chats, so it keeps its name as well as it can.
function find(all, id) {
    return all.find(one => one.id === id) ?? { id: id, name: id, state: "missing", main: false };
}

function company(id) {
    return companies[id] ?? "";
}
