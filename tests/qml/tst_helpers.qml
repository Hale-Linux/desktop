import QtTest
import org.halelinux.desktop as Hale

TestCase {
    name: "Helpers"

    function test_memoAlways_data() {
        return ["", "{", "null", "{}", "[]", "[null,3,{}]", '[{"id":"codex","name":"Codex","state":"ready"}]', '[{"id":"memo","name":"x","state":"missing","main":false}]']
            .map(text => ({ tag: text || "empty", text: text }));
    }
    function test_memoAlways(row) {
        const all = Hale.Helpers.read(row.text);
        compare(all[0].id, "memo");
        compare(all[0].name, row.text.includes('"x"') ? "x" : "Memo");
        compare(all.filter(one => one.main).length, 1);
    }
    function test_read() {
        const all = Hale.Helpers.read(JSON.stringify([{ id: "codex", name: " Co\ndex ", state: "odd", main: true }, { id: "codex", name: "again" },
            { id: "../x", name: "bad" }, { id: "memo", main: true }]));
        compare(all.map(one => one.id).join(), "memo,codex");
        compare(all[1].name, "Co dex");
        compare(all[1].state, "missing");
        compare(all.filter(one => one.main).length, 1);
    }
    // Memo can be without a model of its own; it can never be missing.
    function test_memoSignIn() {
        compare(Hale.Helpers.read('[{"id":"memo","state":"sign-in"},{"id":"codex","state":"ready","main":true}]')[0].state, "sign-in");
        compare(Hale.Helpers.read('[{"id":"memo","state":"missing"}]')[0].state, "ready");
    }
    // Nobody is sent to install what Memo may not offer any more.
    function test_preparable_data() {
        return [{ tag: "sign in", state: "sign-in", main: false, able: true }, { tag: "sign in, main", state: "sign-in", main: true, able: true },
            { tag: "to install", state: "missing", main: false, able: true }, { tag: "gone", state: "missing", main: true, able: false }];
    }
    function test_preparable(row) {
        compare(Hale.Helpers.preparable(row), row.able);
    }
    // Memo that thinks with Claude and Claude are one, and nobody else is.
    function test_through() {
        const list = (name, main) => Hale.Helpers.read(JSON.stringify([{ id: "memo", name: name, state: "ready", main: main === "memo" },
            { id: "claude-code", name: "Claude", state: "ready", main: main === "claude-code" }, { id: "codex", name: "Codex", state: "ready" }]));
        const plain = list("Memo", "memo"), with_ = list("Memo (Claude)", "memo"), claude = list("Memo (Claude)", "claude-code");
        compare(Hale.Helpers.through(plain), "");
        compare(Hale.Helpers.through(with_), "claude-code");
        compare(Hale.Helpers.through(list("Memo (Somebody)", "memo")), "");
        verify(!Hale.Helpers.same(plain, "memo", "claude-code"));
        verify(Hale.Helpers.same(with_, "memo", "claude-code"));
        verify(!Hale.Helpers.same(with_, "memo", "codex"));
        compare(Hale.Helpers.owner(plain, "claude-code", "memo"), "claude-code");
        compare(Hale.Helpers.owner(with_, "claude-code", "memo"), "memo");
        compare(Hale.Helpers.owner(with_, "claude-code", ""), "memo");
        compare(Hale.Helpers.owner(with_, "claude-code", "claude-code"), "claude-code");
        compare(Hale.Helpers.owner(claude, "claude-code", ""), "claude-code");
        compare(Hale.Helpers.owner(with_, "codex", "memo"), "codex");
        verify(Hale.Words.writeTo("memo", "Memo (Claude)").includes("Memo (Claude)"));
    }
    function test_names() {
        compare(Hale.Helpers.find([], "old").name, "old");
        compare(Hale.Helpers.company("codex"), "OpenAI");
        compare(Hale.Helpers.company("somebody"), "");
        verify(Hale.Words.wordsGoTo("Yeni", "").includes("Yeni"));
    }
}
