/*
    The session service, org.halelinux.Session1: the only thing the desktop talks to.

    One object for the whole shell, so there is one connection however many parts look at it.
    Everything keeps working while the service is away: `present` is false, `phase` is "off", and
    calls end in their `failed` function.
*/
pragma Singleton

import QtQuick
import org.kde.plasma.workspace.dbus as DBus
import "Format.js" as Format
import "Helpers.js" as Helpers

Item {
    id: session

    readonly property string name: "org.halelinux.Session1"
    readonly property string path: "/org/halelinux/Session1"

    readonly property bool present: watcher.registered && properties.loaded
    readonly property bool ready: present && flag("Ready")
    readonly property bool configured: present && flag("Configured")
    readonly property string phase: {
        const state = text("State");
        return present && ["idle", "working", "waiting", "failed"].includes(state) ? state : "off";
    }
    readonly property string word: text("Word") || ({
        working: Words.working,
        waiting: Words.waiting,
        failed: Words.failed
    })[phase] || Words.ready
    readonly property string detail: text("Detail")
    readonly property int step: number("Step")
    readonly property int steps: number("Steps")
    readonly property real since: number("Since")
    readonly property int pending: number("Pending")
    // what the person changed about the looks, see Design.js
    readonly property string design: text("Look")
    // the chat the next question goes on in, "" when it begins a new one
    readonly property string chat: text("Chat")
    readonly property string chatTitle: text("ChatTitle")
    // whom one can talk to, Memo first; the main one gets every new chat
    readonly property var assistants: Helpers.read(text("Assistants"))
    readonly property var main: assistants.find(one => one.main)
    readonly property string mood: text("Mood") === "day" ? "day" : text("Mood") === "night" ? "night" : ""

    // It can be asked, even while it sleeps: asking starts it.
    readonly property bool able: configured && phase !== "off"

    // The running or last request, as contract 4 describes it; {} when there is none. Kept up to
    // date only while somebody is looking.
    property var current: ({})
    // whether the service has said what there is since somebody looks
    property bool known: false
    // the id of the last request that the service told about
    property string seen: ""
    property int lookers: 0
    readonly property bool busy: phase === "working" || phase === "waiting"

    signal flowChanged
    signal chatsChanged

    function look(): void {
        if (lookers === 0) {
            forget();
        }
        lookers += 1;
        refresh();
    }

    function lookAway(): void {
        lookers = Math.max(0, lookers - 1);
    }

    // `failed` gets the name of the error, without the part all of them share. The question stays,
    // as one that failed, so that it can be asked again. `fresh` begins a new chat.
    function ask(question: string, fresh: bool, failed: var): void {
        const asked = question.trim();
        current = { id: "", ask: asked, state: "working", answer: "", steps: [] };
        const waits = () => current.id === "" && current.ask === asked;
        const words = new DBus.string(asked);
        call(fresh ? "AskIn" : "Ask", fresh ? "(ssas)" : "(s)", fresh ? [new DBus.string(""), words, []] : [words], id => {
            if (waits()) {
                current = Object.assign({}, current, { id: String(id) });
            }
            fetch.restart();
        }, reason => {
            if (waits()) {
                current = Object.assign({}, current, { state: "failed" });
            }
            failed?.(reason);
        });
    }

    // The same in a chat that was chosen, "" for a new one, with pictures given by their paths. `begun`
    // gets the id of the request.
    function askIn(chat: string, question: string, pictures: var, begun: var, failed: var): void {
        call("AskIn", "(ssas)", [new DBus.string(chat), new DBus.string(question.trim()),
            Array.from(pictures, path => new DBus.string(path))], id => {
            begun?.(String(id));
            fetch.restart();
        }, failed);
    }

    // A new chat with an assistant that was chosen for it alone.
    function askWith(assistant: string, question: string, pictures: var, begun: var, failed: var): void {
        call("AskWith", "(ssas)", [new DBus.string(assistant), new DBus.string(question.trim()),
            Array.from(pictures, path => new DBus.string(path))], id => {
            begun?.(String(id));
            fetch.restart();
        }, failed);
    }

    function setAssistant(id: string, failed: var): void {
        call("SetAssistant", "(s)", [new DBus.string(id)], undefined, failed);
    }

    // Opens the place where it is installed or signed in.
    function prepareAssistant(id: string, done: var, failed: var): void {
        call("PrepareAssistant", "(s)", [new DBus.string(id)], done, failed);
    }

    // The next question goes on in the last chat, however old it is.
    function goOn(failed: var): void {
        call("Ask", "(s)", [new DBus.string("devam")], undefined, failed);
    }

    // Newest first. This and the next one wake the assistant, so they are for when somebody looks.
    function chats(limit: int, done: var, failed: var): void {
        call("Chats", "(i)", [new DBus.int32(limit)], json => done(Format.parse(json, [])), failed);
    }

    function history(chat: string, done: var, failed: var): void {
        call("History", "(s)", [new DBus.string(chat)], json => done(Format.parse(json, {})), failed);
    }

    function openChat(chat: string, done: var, failed: var): void {
        call("OpenChat", "(s)", [new DBus.string(chat)], done, failed);
    }

    function deleteChat(chat: string, done: var, failed: var): void {
        call("DeleteChat", "(s)", [new DBus.string(chat)], done, failed);
    }

    function cancel(id: string): void {
        call("Cancel", "(s)", [new DBus.string(id)], () => fetch.restart(), () => fetch.restart());
    }

    // Taking something back can itself need approval; then the stream shows how it goes on.
    function undo(event: string, done: var, failed: var): void {
        call("Undo", "(s)", [new DBus.string(event)], json => {
            const status = String(Format.parse(json, {}).status ?? "ok");
            if (["ok", "running", "pending_approval"].includes(status)) {
                done?.(status);
            } else {
                failed?.(status);
            }
        }, failed);
    }

    // The answer to a question Memo asks inside the session.
    function decide(id: string, allow: bool): void {
        call("Decide", "(sb)", [new DBus.string(id), new DBus.bool(allow)], () => fetch.restart(), () => fetch.restart());
    }

    function retry(event: string, failed: var): void {
        call("Retry", "(s)", [new DBus.string(event)], undefined, failed);
    }

    function openApproval(): void {
        call("OpenApproval", "", []);
    }

    // `done` when the window is on its way.
    function openAssistant(done: var, failed: var): void {
        call("OpenAssistant", "", [], done, failed);
    }

    // Newest first; `before` in milliseconds, 0 for the newest there are.
    function flow(limit: int, before: real, done: var, failed: var): void {
        call("Flow", "(ix)", [new DBus.int32(limit), new DBus.int64(before)],
            json => done(Format.parse(json, [])), failed);
    }

    function forget(): void {
        current = {};
        known = false;
    }

    function refresh(): void {
        if (!present) {
            lose();
            return;
        }
        call("Current", "", [], json => {
            const now = Format.parse(json, {});
            const id = String(now.id ?? "");
            // an answer that was on its way when the person already asked the next thing
            if (current.id === "" && now.ask !== current.ask && (current.state === "working" || id === seen)) {
                return;
            }
            // before the first question there is nothing, or something without an id
            if (id === "") {
                lose();
            } else {
                seen = id;
                current = now;
                known = true;
            }
        }, () => {});
    }

    // The service went away, or came back without the request. What somebody is reading stays.
    function lose(): void {
        if (current.state === "working" || current.state === "waiting") {
            const steps = Array.from(current.steps ?? [], step => step.state === "working" ? Object.assign({}, step, { state: "failed" }) : step);
            current = Object.assign({}, current, { state: "failed", answer: Words.interrupted, pending: null, steps: steps });
        }
        known = true;
    }

    function call(member: string, signature: string, args: var, done: var, failed: var): void {
        const message = { service: name, path: path, iface: name, member: member };
        if (signature !== "") {
            message.signature = signature;
            message.arguments = args;
        }
        DBus.SessionBus.asyncCall(message, reply => done?.(plain(reply.value)),
            reply => failed?.(String(reply.error.name).replace(/^.*\./, "")));
    }

    // What was read arrives wrapped in a type of D-Bus, what changed later arrives without.
    function plain(value: var): var {
        return value?.value ?? value;
    }

    function flag(key: string): bool {
        return plain(properties.properties[key]) === true;
    }

    function text(key: string): string {
        const value = plain(properties.properties[key]);
        return typeof value === "string" ? value : "";
    }

    function number(key: string): real {
        const value = Number(plain(properties.properties[key]));
        return Number.isFinite(value) ? value : 0;
    }

    onPresentChanged: if (lookers > 0) {
        refresh();
    }

    DBus.DBusServiceWatcher {
        id: watcher
        busType: DBus.BusType.Session
        watchedService: session.name
        onRegisteredChanged: properties.loaded = false
    }

    DBus.Properties {
        id: properties
        property bool loaded: false
        busType: DBus.BusType.Session
        service: watcher.registered ? session.name : ""
        path: session.path
        iface: session.name
        onRefreshed: loaded = properties.properties["State"] !== undefined
        onPropertiesChanged: if (session.lookers > 0) {
            fetch.start();
        }
    }

    DBus.SignalWatcher {
        busType: DBus.BusType.Session
        service: session.name
        path: session.path
        iface: session.name

        function dbusChatsChanged(): void {
            session.chatsChanged();
        }

        function dbusFlowChanged(): void {
            session.flowChanged();
        }

        // Answers arrive in small pieces. The service keeps the whole, so it is read again a few
        // times a second instead of putting the pieces together here.
        function dbusAnswer(id: string, kind: string, text: string): void {
            if (session.lookers > 0 && !fetch.running) {
                fetch.start();
            }
        }
    }

    Timer {
        id: fetch
        interval: 100
        onTriggered: session.refresh()
    }
}
