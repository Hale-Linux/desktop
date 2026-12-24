/*
    The chat that is open and the list of all: what the service knows, together with the question that
    is on its way or being worked on.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: chat

    // "" for a new one
    property string at: ""
    property string title: ""
    property var messages: []
    property var list: []
    property bool open: false
    property bool loading: false
    // why something did not happen, in words
    property string trouble: ""
    // a question that the service has not taken over yet
    property var sent: null
    // the request whose answer is among the messages already
    property string settled: ""

    readonly property var current: Hale.Session.current
    readonly property bool here: at !== "" && current.chat === at
    readonly property bool runs: here && ["working", "waiting"].includes(current.state)
    // the request can be known a moment before the state of the service
    readonly property bool busy: sent !== null || runs || Hale.Session.busy
    readonly property bool blank: at === "" && sent === null
    signal refused(string text, var pictures)
    signal answered(string text)

    // everything there is to show, oldest first
    readonly property var rows: {
        const all = Array.from(messages);
        const now = here && current.id !== settled ? current : null;
        const last = all[all.length - 1];
        let shown = now?.pictures ?? album;
        if (now && last?.from === "you" && last.text === now.ask) {
            // a request that broke off is written down without its answer
            shown = last.pictures ?? shown;
            all.pop();
        }
        if (now) {
            all.push({ from: "you", text: now.ask, pictures: shown, time: 0 });
            all.push({ from: "memo", text: String(now.answer ?? ""), steps: now.steps ?? [], state: now.state, pending: now.pending ?? null, id: now.id, time: 0 });
        } else if (sent) {
            all.push({ from: "you", text: sent.text, pictures: sent.pictures, time: 0 });
            all.push({ from: "memo", text: "", steps: [], state: "working", pending: null, id: "", time: 0 });
        }
        return all;
    }
    // the pictures of the question that runs
    property var album: []

    function begin(): void {
        open = true;
        Hale.Session.look();
        read();
    }
    function end(): void {
        open = false;
        Hale.Session.lookAway();
    }

    property bool chosen: false
    function read(): void {
        if (!open || !Hale.Session.able) {
            return;
        }
        Hale.Session.chats(200, all => {
            chat.list = all;
            const now = all.find(one => one.id === chat.at);
            if (now) {
                chat.title = now.title;
            } else if (chat.at !== "" && !chat.runs) {
                // it was deleted somewhere else
                chat.fresh();
            }
            if (!chat.chosen && chat.at === "" && chat.sent === null) {
                chat.chosen = true;
                const latest = all.find(one => one.current) ?? all[0];
                if (latest) {
                    chat.go(latest.id);
                }
            }
        }, chat.say);
        load();
    }

    property int asked: 0
    function load(): void {
        if (at === "" || !open) {
            loading = false;
            return;
        }
        const wanted = at, turn = ++asked, id = here && !runs ? String(current.id) : "";
        Hale.Session.history(wanted, told => {
            if (chat.at !== wanted || chat.asked !== turn) {
                return;
            }
            const all = told.messages ?? [];
            const last = all[all.length - 1], before = all[all.length - 2];
            if (id !== "" && id === chat.current.id && (chat.current.state === "done" || last?.from === "memo" && before?.text === chat.current.ask)) {
                chat.settled = id;
            }
            chat.messages = all;
            chat.title = told.title ?? chat.title;
            chat.loading = false;
        }, reason => {
            if (chat.at === wanted && chat.asked === turn) {
                chat.loading = false;
                chat.say(reason);
            }
        });
    }

    function go(id: string): void {
        chosen = true;
        trouble = "";
        if (id !== at) {
            at = id;
            title = list.find(one => one.id === id)?.title ?? "";
            messages = [];
            album = [];
            settled = "";
            loading = true;
        }
        load();
    }
    function fresh(): void {
        chosen = true;
        trouble = "";
        at = "";
        title = "";
        messages = [];
        album = [];
        settled = "";
        loading = false;
    }
    // the next older or newer one
    function step(by: int): void {
        if (list.length === 0) {
            return;
        }
        const now = list.findIndex(one => one.id === at);
        go(list[now < 0 ? 0 : (now + by + list.length) % list.length].id);
    }

    function ask(text: string, pictures: var): void {
        if (busy) {
            refused(text, pictures);
            trouble = Hale.Words.memoBusy;
            return;
        }
        trouble = "";
        sent = { text: text, pictures: pictures, id: "" };
        album = pictures;
        Hale.Session.askIn(at, text, pictures, id => {
            if (chat.sent) {
                chat.sent = Object.assign({}, chat.sent, { id: id });
                chat.meet();
            }
        }, reason => {
            chat.sent = null;
            chat.album = [];
            // the text that comes back clears what was said before
            chat.refused(text, pictures);
            if (reason === "Invalid" && pictures.length > 1) {
                chat.trouble = Hale.Words.onePicture;
            } else if (reason === "Invalid" && pictures.length > 0) {
                chat.trouble = Hale.Words.badPicture;
            } else {
                chat.say(reason);
            }
        });
    }

    // the service has the question now, and says in which chat
    function meet(): void {
        if (sent && sent.id !== "" && current.id === sent.id) {
            if (at === "" && current.chat) {
                at = current.chat;
                title = sent.text;
            }
            sent = null;
        }
    }

    function remove(id: string): void {
        Hale.Session.deleteChat(id, () => {
            if (chat.at === id) {
                chat.fresh();
            }
            chat.read();
        }, chat.say);
    }

    function say(reason: string): void {
        trouble = reason === "Busy" ? Hale.Words.memoBusy : reason === "Unknown" ? Hale.Words.chatGone
            : reason === "NotReady" ? Hale.Words.memoNotReady : Hale.Words.notPassed;
    }

    onCurrentChanged: meet()
    property bool ran: false
    onRunsChanged: {
        if (ran && !runs && here) {
            answered(String(current.answer ?? ""));
            soon.restart();
        }
        ran = runs;
    }
    Connections {
        target: Hale.Session
        function onChatsChanged(): void {
            soon.restart();
        }
        function onAbleChanged(): void {
            if (!Hale.Session.able && chat.sent) {
                // nobody will take this question over any more
                const lost = chat.sent;
                chat.sent = null;
                chat.album = [];
                chat.refused(lost.text, lost.pictures);
                chat.trouble = Hale.Words.notPassed;
            }
            soon.restart();
        }
    }
    Timer {
        id: soon
        interval: 150
        onTriggered: chat.read()
    }
}
