/*
    Which page lies in the sheet of the field, and asking Memo from it.
*/
import QtQuick
import org.halelinux.desktop as Hale

Item {
    id: pages

    // start, index, request or setup
    property string at: "start"
    // why a question did not reach Memo
    property string trouble: ""
    // Memo's window did not come
    property bool shut: false
    // somebody clicked on the words of the field, not on the Meta key: they want what it tells
    property bool sought: false
    // The next question shall begin a new chat, although it could go on in the last one.
    property bool fresh: false
    // Somebody asked for the last chat, so the empty line says that it is chosen.
    property bool picked: false
    readonly property bool goesOn: !fresh && Hale.Session.chat !== ""
    signal leave
    property bool open: false
    // Memo finished while nobody was looking
    property bool unseen: false
    property bool worked: false

    // where a question goes, in words
    function aim(typed: string): string {
        const asked = Hale.Format.onward(typed) !== "";
        return asked || goesOn ? Hale.Words.goesOn(Hale.Session.chatTitle) : Hale.Words.newChat;
    }

    function turn(): void {
        if (goesOn) {
            fresh = true;
            picked = false;
        } else {
            fresh = false;
            picked = true;
            if (Hale.Session.chat === "") {
                Hale.Session.goOn(undefined);
            }
        }
    }

    function begin(): void {
        open = true;
        fresh = false;
        picked = false;
        at = Hale.Session.busy || unseen && Hale.Session.current.ask ? "request" : "start";
        unseen = false;
        trouble = "";
        shut = false;
        Hale.Session.look();
    }

    // A question from Memo's window, a routine or another assistant has no page here.
    function follow(): void {
        const mine = ["working", "waiting"].includes(Hale.Session.current.state);
        if (sought && !mine && Hale.Session.phase === "waiting") {
            at = "start";
            if (Hale.Session.pending > 0) {
                Hale.Session.openApproval();
                leave();
            } else {
                openMemo();
            }
        }
        sought = false;
    }

    function end(): void {
        sought = false;
        open = false;
        at = "start";
        Hale.Session.lookAway();
    }

    function ask(text: string): void {
        shut = false;
        const word = Hale.Format.onward(text);
        if (word === "alone") {
            fresh = false;
            picked = true;
            Hale.Session.goOn(undefined);
            at = "start";
            return;
        }
        if (!Hale.Session.busy) {
            trouble = "";
            const alone = fresh && word === "";
            fresh = false;
            picked = false;
            Hale.Session.ask(text, alone, reason => {
                if (reason === "Busy") {
                    // something else began in the same moment, and that is what there is to see
                    Hale.Session.forget();
                    Hale.Session.refresh();
                } else {
                    trouble = Hale.Words.notPassed;
                }
            });
        }
        at = "request";
    }

    // The sheet stays until Memo's window comes: it says so when there is none.
    function openMemo(): void {
        shut = false;
        Hale.Session.openAssistant(() => leave(), () => shut = open);
    }

    Component.onCompleted: worked = Hale.Session.busy

    Connections {
        target: Hale.Session
        // The service does not know the request any more.
        function onKnownChanged(): void {
            if (Hale.Session.known && !Hale.Session.current.ask && pages.at === "request") {
                pages.at = "start";
            }
            if (Hale.Session.known && pages.open) {
                pages.follow();
            }
        }
        function onPhaseChanged(): void {
            if (pages.worked && !pages.open && ["idle", "failed"].includes(Hale.Session.phase)) {
                pages.unseen = true;
            }
            pages.worked = Hale.Session.busy;
        }
    }
}
