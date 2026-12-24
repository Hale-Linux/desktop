import QtCore
import QtQuick
import QtTest
import org.halelinux.desktop as Hale
import org.kde.plasma.workspace.dbus as DBus
import "../../plasmoids/org.halelinux.panel/contents/ui" as Panel

// The side panel and the chats of the session service.
TestCase {
    id: test
    name: "Panel"
    when: windowShown
    width: 500
    height: 1000
    visible: true

    Rectangle {
        anchors.fill: parent
        color: Hale.Look.sheet
    }
    Panel.Talk {
        id: talk
        anchors.fill: parent
    }
    SignalSpy {
        id: refused
        target: test.chat
        signalName: "refused"
    }
    readonly property Panel.Chat chat: find(talk, item => item instanceof Panel.Chat)
    readonly property Panel.Write write: find(talk, item => item instanceof Panel.Write)
    readonly property Item input: find(write, item => item instanceof TextEdit)

    function find(from: Item, fits: var): Item {
        for (const child of from.children) {
            const found = fits(child) ? child : find(child, fits);
            if (found) {
                return found;
            }
        }
        return null;
    }
    function command(member: string, signature: string, value: var): void {
        let answered = false;
        DBus.SessionBus.asyncCall({ service: Hale.Session.name, path: Hale.Session.path, iface: "org.halelinux.Fake1",
            member: member, signature: signature, arguments: [value] }, () => answered = true, reply => fail(reply.error.message));
        tryVerify(() => answered);
    }
    function scene(name: string, phase: string): void {
        command("Scene", "(s)", new DBus.string(name));
        tryCompare(Hale.Session, "phase", phase);
    }

    function init(): void {
        tryCompare(Hale.Session, "present", true);
        scene("idle", "idle");
        chat.fresh();
        chat.chosen = false;
        input.clear();
        write.album.clear();
        refused.clear();
        talk.begin();
        tryVerify(() => chat.list.length > 0);
        tryVerify(() => chat.at !== "" && chat.messages.length > 0);
    }
    function cleanup(): void {
        talk.end();
    }

    function test_opensWithTheLastChat(): void {
        compare(chat.at, (chat.list.find(one => one.current) ?? chat.list[0]).id);
        verify(chat.title !== "");
        compare(chat.rows.length, chat.messages.length);
    }

    function test_question(): void {
        const at = chat.at, before = chat.rows.length;
        input.text = "  çay yerine kahve olsun ";
        write.send();
        compare(input.text, "");
        compare(chat.rows.length, before + 2);
        compare(chat.rows[before].text, "çay yerine kahve olsun");
        verify(chat.busy);
        tryVerify(() => chat.runs);
        compare(chat.rows.length, before + 2);
        tryVerify(() => !chat.busy, 20000);
        tryVerify(() => chat.settled !== "");
        compare(chat.at, at);
        compare(chat.rows.length, before + 2);
        verify(chat.rows[before + 1].text !== "");
    }

    function test_newChat(): void {
        const count = chat.list.length;
        talk.fresh();
        verify(chat.blank);
        chat.ask("bana bir şaka anlat", []);
        verify(!chat.blank);
        tryVerify(() => chat.at !== "");
        compare(chat.rows.length, 2);
        tryVerify(() => !chat.busy, 20000);
        tryVerify(() => chat.list.length === count + 1);
        compare(chat.rows.length, 2);
    }

    // What was typed and chosen comes back when it did not get through.
    function test_refused(): void {
        write.album.paths = ["/nowhere/a.png", "/nowhere/b.png"];
        input.text = "şuna benzet";
        write.send();
        tryCompare(refused, "count", 1);
        compare(write.trouble, Hale.Words.badPictures);
        compare(input.text, "şuna benzet");
        compare(write.album.paths.length, 2);
        verify(!chat.busy);
    }
    function test_busy(): void {
        scene("working", "working");
        const at = chat.at;
        input.text = "bir şey daha";
        write.send();
        compare(input.text, "bir şey daha");
        compare(write.trouble, Hale.Words.memoBusy);
        compare(chat.at, at);
    }

    // Something asked in between is allowed, and nothing that was said before is lost.
    function test_allowed(): void {
        chat.go("C1");
        tryVerify(() => chat.messages.length > 0);
        const before = chat.rows.length;
        scene("asking", "waiting");
        tryVerify(() => chat.rows.length === before + 2 && chat.rows[before + 1].pending !== null);
        Hale.Session.decide(chat.rows[before + 1].pending.id, true);
        tryVerify(() => !chat.busy);
        tryVerify(() => chat.settled !== "");
        compare(chat.rows.length, before + 2);
        verify(chat.rows[before + 1].text !== "");
        chat.ask("bir soru daha", []);
        tryVerify(() => chat.runs);
        compare(chat.rows.length, before + 4);
        tryVerify(() => !chat.busy, 20000);
    }

    function test_change(): void {
        const first = chat.at;
        talk.step(1);
        verify(chat.at !== first);
        tryVerify(() => chat.messages.length > 0);
        talk.step(-1);
        compare(chat.at, first);
        talk.listing = true;
        verify(talk.back());
        verify(!talk.back());
    }
    function test_delete(): void {
        const id = chat.list[chat.list.length - 1].id, count = chat.list.length;
        chat.go(id);
        chat.remove(id);
        tryVerify(() => chat.list.length === count - 1);
        verify(chat.at !== id);
        chat.go("nobody");
        tryCompare(chat, "trouble", Hale.Words.chatGone);
    }
    // the draft outlives closing
    function test_draft(): void {
        input.text = "yarım kalan";
        talk.end();
        talk.begin();
        compare(input.text, "yarım kalan");
    }
    function test_long(): void {
        command("Long", "(i)", new DBus.int32(400));
        tryVerify(() => chat.list.some(one => one.id === "L1"));
        chat.go("L1");
        tryVerify(() => chat.messages.length === 100);
        const said = find(talk, item => item instanceof Panel.Said);
        waitForRendering(talk);
        verify(said.atYEnd, "the end is in sight");
        const laid = said.contentItem.children.length;
        verify(laid < 40, laid + " things are laid out");
    }
    readonly property string helpers: JSON.stringify([{ id: "memo", name: "Memo", state: "ready", main: true },
        { id: "claude-code", name: "Claude", state: "ready", main: false }, { id: "codex", name: "Codex", state: "sign-in", main: false }])

    // Another assistant begins a new chat, says so before, and never gets what was meant for Memo.
    function test_another(): void {
        compare(chat.who.id, "memo");
        const before = chat.at;
        input.text = "bir plan yap";
        chat.choose("claude-code");
        verify(chat.blank && chat.turned);
        compare(chat.who.name, "Claude");
        verify(chat.notice.includes("Anthropic"));
        compare(input.text, "bir plan yap");
        write.send();
        tryVerify(() => chat.at !== "" && chat.at !== before);
        compare(chat.who.id, "claude-code");
        tryVerify(() => !chat.busy, 20000);
        tryVerify(() => chat.list.some(one => one.id === chat.at && one.assistant === "claude-code"));
        compare(chat.ownerOf(chat.list.find(one => one.id === chat.at)), "Claude");
        // the main one is still Memo, and the company is told once
        compare(Hale.Session.main.id, "memo");
        talk.fresh();
        compare(chat.who.id, "memo");
        chat.choose("claude-code");
        compare(chat.notice, "");
        // an older chat keeps its own
        chat.go(before);
        compare(chat.who.id, "memo");
    }
    // Memo thinks with Claude itself: its chats are listed as those of Claude, and nothing changes hands.
    function test_memoThroughAnother(): void {
        command("Assistants", "(s)", new DBus.string(helpers.replace('"Memo"', '"Memo (Claude)"')));
        tryVerify(() => Hale.Session.assistants[0].name === "Memo (Claude)");
        talk.fresh();
        input.text = "bir plan yap";
        write.send();
        tryVerify(() => chat.at !== "");
        const begun = chat.at;
        tryVerify(() => !chat.busy, 20000);
        tryVerify(() => chat.list.some(one => one.id === begun && one.assistant === "claude-code"));
        tryVerify(() => chat.settled !== "");
        compare(chat.who.name, "Memo (Claude)");
        compare(chat.ownerOf(chat.list.find(one => one.id === begun)), "", "every chat is one of Memo");
        // it goes on, also when it is opened again or the other of the two is chosen
        chat.go(chat.list.find(one => one.id !== begun).id);
        chat.go(begun);
        compare(chat.who.id, "memo");
        chat.choose("claude-code");
        compare(chat.at, begun);
        compare(chat.who.name, "Claude");
        const count = chat.list.length;
        input.text = "devam";
        write.send();
        tryVerify(() => chat.runs);
        compare(chat.at, begun);
        tryVerify(() => !chat.busy, 20000);
        compare(chat.list.length, count);
        // somebody else still begins a new one
        chat.choose("codex");
        verify(chat.blank && chat.turned);
        command("Assistants", "(s)", new DBus.string(helpers));
        tryVerify(() => Hale.Session.assistants[0].name === "Memo");
    }
    function test_anotherNotReady(): void {
        chat.choose("codex");
        chat.ask("merhaba", []);
        tryCompare(refused, "count", 1);
        verify(/giriş|signed in/.test(write.trouble), "the sentence of the service is shown: " + write.trouble);
        compare(input.text, "merhaba", "what was written is not lost");
        verify(chat.blank);
    }
    // Memo has no model, but somebody else can be asked.
    function test_withoutMemo(): void {
        command("Assistants", "(s)", new DBus.string('[{"id":"memo","state":"sign-in","main":true},{"id":"claude-code","name":"Claude","state":"ready"}]'));
        scene("unconfigured", "off");
        tryCompare(Hale.Session, "configured", false);
        talk.fresh();
        verify(chat.reachable);
        verify(!chat.able);
        verify(!write.visible, "nobody writes to somebody who is not there");
        const other = find(talk, item => item.text === Hale.Words.writeTo("claude-code", "Claude") && item.triggered !== undefined);
        verify(other);
        other.triggered();
        verify(chat.able);
        verify(write.visible);
        chat.ask("merhaba", []);
                tryVerify(() => chat.at !== "" && chat.owner === "claude-code");
        tryVerify(() => !chat.busy);
        command("Assistants", "(s)", new DBus.string(helpers));
        scene("idle", "idle");
        tryCompare(Hale.Session, "configured", true);
    }
    function test_main(): void {
        Hale.Session.setAssistant("claude-code", reason => fail(reason));
        tryVerify(() => Hale.Session.main.id === "claude-code");
        compare(chat.who.id, "memo", "a chat that has begun keeps its own");
        talk.fresh();
        compare(chat.who.id, "claude-code");
        command("Assistants", "(s)", new DBus.string(helpers));
        tryVerify(() => Hale.Session.main.id === "memo");
        // a list without Memo has it all the same
        command("Assistants", "(s)", new DBus.string('[{"id":"codex","name":"Codex","state":"missing"}]'));
        tryVerify(() => Hale.Session.assistants.length === 2);
        compare(Hale.Session.assistants[0].id, "memo");
        compare(Hale.Session.main.id, "memo");
        command("Assistants", "(s)", new DBus.string(helpers));
        tryVerify(() => Hale.Session.assistants.length === 3);
    }

    function test_albumTakesFour(): void {
        compare(write.album.addAll(["file:///a.png", "file:///b.jpg", "file:///c.webp", "file:///d.jpeg", "file:///e.png"]), 4);
        compare(write.album.trouble, Hale.Words.fourPictures);
        write.album.clear();
        compare(write.album.addAll(["https://example.org/a.png", "file:///a.pdf"]), 0);
        compare(write.album.trouble, Hale.Words.badPicture);
        compare(write.album.addAll(["file:///a.pdf", "file:///a.png"]), 1);
        compare(write.album.trouble, Hale.Words.badPicture, "one that was left out is not passed over in silence");
        write.album.clear();
    }
    // The first question of a session can come from here, also after one of the field that failed.
    function test_firstQuestion_data(): var {
        return [{ tag: "nothing before", current: ({}) }, { tag: "one that failed", current: { id: "", ask: "eski", state: "failed", answer: "", steps: [] } }];
    }
    function test_firstQuestion(data: var): void {
        Hale.Session.refresh();
        wait(300);
        verify(!Hale.Session.current.id);
        if (data.current.id !== undefined) {
            Hale.Session.current = data.current;
        }
        input.text = "ilk soru";
        write.send();
        tryVerify(() => chat.runs, 5000);
        tryVerify(() => !chat.busy, 20000);
        compare(refused.count, 0);
    }
    // Four go with one question, one that was taken out does not, and the chat shows them all.
    function test_fourPictures(): void {
        const folder = String(StandardPaths.writableLocation(StandardPaths.RuntimeLocation)).replace("file://", "");
        const all = [1, 2, 3, 4, 5].map(n => folder + "/hale-test-" + n + ".png");
        let kept = 0;
        for (const path of all) {
            verify(input.grabToImage(result => kept += result.saveToFile(path) ? 1 : 0, Qt.size(20, 20)));
        }
        tryVerify(() => kept === 5);
        compare(write.album.addAll(all.map(path => "file://" + path)), 4);
        compare(write.trouble, Hale.Words.fourPictures);
        write.album.take(1);
        compare(write.trouble, "");
        verify(write.album.add(all[4]));
        const sent = [all[0], all[2], all[3], all[4]].join();
        input.text = "bunlara bak";
        write.send();
        compare(write.album.paths.length, 0);
        tryVerify(() => chat.runs);
        tryVerify(() => !chat.busy, 20000);
        compare(refused.count, 0);
        tryVerify(() => chat.settled !== "");
        const asked = chat.rows[chat.rows.length - 2];
        compare(asked.text, "bunlara bak");
        compare(Array.from(asked.pictures).join(), sent);
    }
    function test_off(): void {
        scene("off", "off");
        verify(!write.visible);
    }
}
