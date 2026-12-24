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
    signal leave
    property bool open: false
    // Memo finished while nobody was looking
    property bool unseen: false
    property bool worked: false

    function begin(): void {
        open = true;
        at = Hale.Session.busy || unseen ? "request" : "start";
        unseen = false;
        trouble = "";
        shut = false;
        Hale.Session.look();
    }

    function end(): void {
        open = false;
        at = "start";
        Hale.Session.lookAway();
    }

    function ask(text: string): void {
        shut = false;
        if (!Hale.Session.busy) {
            trouble = "";
            Hale.Session.ask(text, reason => {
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
        }
        function onPhaseChanged(): void {
            if (pages.worked && !pages.open && ["idle", "failed"].includes(Hale.Session.phase)) {
                pages.unseen = true;
            }
            pages.worked = Hale.Session.busy;
        }
    }
}
