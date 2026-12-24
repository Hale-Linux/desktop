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
        compare(all[0].name, "Memo");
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
    function test_names() {
        compare(Hale.Helpers.find([], "old").name, "old");
        compare(Hale.Helpers.company("codex"), "OpenAI");
        compare(Hale.Helpers.company("somebody"), "");
        verify(Hale.Words.wordsGoTo("Yeni", "").includes("Yeni"));
    }
}
