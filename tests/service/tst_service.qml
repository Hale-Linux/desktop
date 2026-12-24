import QtQuick
import QtTest
import org.halelinux.desktop as Hale
import org.kde.plasma.workspace.dbus as DBus
import "../../plasmoids/org.halelinux.field/contents/ui" as Field
import "../../plasmoids/org.halelinux.flow/contents/ui" as Flow

// The desktop and the session service, from the first question to a service that goes away.
TestCase {
    name: "Service"

    Field.Pages {
        id: pages
    }
    SignalSpy {
        id: leaving
        target: pages
        signalName: "leave"
    }
    Flow.Stream {
        id: stream
        width: 460
        height: 700
    }

    Component {
        id: paper
        Hale.Sheet {
            property alias stream: inside
            area: Qt.rect(0, 0, 1920, 1080)
            stand: Hale.Sheet.Stand.Right
            hideOnWindowDeactivate: false
            paperWidth: 520
            paperHeight: Math.min(30 + inside.wanted + stripPart, 680)
            onOpened: inside.active = true
            onClosed: inside.active = false
            Flow.Stream {
                id: inside
                anchors { fill: parent; leftMargin: 34; rightMargin: 40; topMargin: 30 }
            }
        }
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

    function initTestCase(): void {
        tryCompare(Hale.Session, "present", true);
    }

    function cleanup(): void {
        if (pages.open) {
            pages.end();
        }
        pages.unseen = false;
        stream.active = false;
        tryCompare(Hale.Session, "present", true);
        scene("empty", "idle");
    }

    function test_state_data(): var {
        return [
            { tag: "idle", phase: "idle", able: true, busy: false },
            { tag: "working", phase: "working", able: true, busy: true },
            { tag: "waiting", phase: "waiting", able: true, busy: true },
            { tag: "failed", phase: "failed", able: true, busy: false },
            { tag: "off", phase: "off", able: false, busy: false }
        ];
    }
    function test_state(data: var): void {
        scene(data.tag, data.phase);
        compare(Hale.Session.able, data.able);
        compare(Hale.Session.busy, data.busy);
        verify(Hale.Session.word !== "");
    }

    // The way to set Memo up. A sheet that closes before its window is there would leave nothing.
    function test_setUp(): void {
        scene("unconfigured", "off");
        pages.begin();
        leaving.clear();
        pages.openMemo();
        tryCompare(leaving, "count", 1);
        compare(pages.shut, false);
    }
    function test_setUpWithoutWindow(): void {
        scene("shut", "off");
        pages.begin();
        leaving.clear();
        pages.openMemo();
        tryCompare(pages, "shut", true);
        compare(leaving.count, 0);
        // the next time it is tried anew
        pages.end();
        pages.begin();
        compare(pages.shut, false);
    }

    // Before anything was ever asked there is nothing to show, and the first question must stay.
    function test_firstQuestion(): void {
        pages.begin();
        tryCompare(Hale.Session, "known", true);
        compare(pages.at, "start");
        pages.ask("  yarın hava nasıl?  ");
        compare(pages.at, "request");
        compare(Hale.Session.current.ask, "yarın hava nasıl?");
        tryVerify(() => Hale.Session.current.id !== "");
        tryVerify(() => Hale.Session.current.state === "done", 15000);
        compare(pages.at, "request");
        compare(pages.trouble, "");
        verify(Hale.Session.current.answer.length > 20);
    }

    function test_openWhileWorking(): void {
        scene("working", "working");
        pages.begin();
        compare(pages.at, "request");
        tryVerify(() => String(Hale.Session.current.ask).startsWith("wifi"));
        pages.ask("başka bir şey sor");
        compare(pages.at, "request");
        verify(Hale.Session.current.ask.startsWith("wifi"));
    }

    // Somebody else asks in the same moment. One of the two is answered, and that one is shown.
    function test_twoAtOnce(): void {
        let other = "";
        pages.begin();
        tryCompare(Hale.Session, "known", true);
        Hale.Session.call("Ask", "(s)", [new DBus.string("ilk soran benim")], () => other = "asked", name => other = name);
        pages.ask("ben de sordum ama");
        tryVerify(() => other !== "");
        verify(["asked", "Busy"].includes(other), other);
        tryVerify(() => Hale.Session.current.ask === (other === "asked" ? "ilk soran benim" : "ben de sordum ama")
            && Hale.Session.current.id !== "");
        compare(pages.at, "request");
        compare(pages.trouble, "");
        tryVerify(() => Hale.Session.current.state === "done", 15000);
    }

    function test_refused(): void {
        scene("off", "off");
        pages.begin();
        tryCompare(Hale.Session, "known", true);
        pages.ask("yazıcıyı ekler misin");
        tryCompare(pages, "trouble", Hale.Words.notPassed);
        compare(pages.at, "request");
        compare(Hale.Session.current.ask, "yazıcıyı ekler misin");
        compare(Hale.Session.current.state, "failed");
    }

    function test_unseen(): void {
        scene("working", "working");
        scene("done", "idle");
        verify(pages.unseen);
        pages.begin();
        compare(pages.at, "request");
        tryVerify(() => Hale.Session.current.state === "done");
        verify(!pages.unseen);
    }

    // The same, but the service has forgotten it.
    function test_unseenButGone(): void {
        scene("working", "working");
        scene("empty", "idle");
        pages.begin();
        tryCompare(pages, "at", "start");
    }

    function test_away(): void {
        scene("working", "working");
        pages.begin();
        tryVerify(() => Hale.Session.current.state === "working");
        command("Away", "(i)", new DBus.int32(900));
        tryCompare(Hale.Session, "present", false);
        compare(Hale.Session.phase, "off");
        compare(pages.at, "request");
        compare(Hale.Session.current.state, "failed");
        compare(Hale.Session.current.answer, Hale.Words.interrupted);
        verify(!Hale.Session.current.steps.some(step => step.state === "working"));
        // it is back and knows better
        tryCompare(Hale.Session, "phase", "working");
        tryVerify(() => Hale.Session.current.state === "working");
        compare(pages.at, "request");
    }

    function test_decide(): void {
        scene("asking", "waiting");
        pages.begin();
        tryVerify(() => (Hale.Session.current.pending ?? null) !== null);
        compare(Hale.Session.current.pending.where, "here");
        Hale.Session.decide(Hale.Session.current.pending.id, true);
        tryVerify(() => Hale.Session.current.state === "done");
        verify(!Hale.Session.busy);
    }

    // The words of the field lead to a question that is asked in Memo's window; the Meta key does not.
    function test_elsewhere(): void {
        scene("elsewhere", "waiting");
        leaving.clear();
        pages.begin();
        tryVerify(() => Hale.Session.known);
        wait(100);
        compare(leaving.count, 0);
        pages.end();
        pages.sought = true;
        pages.begin();
        tryCompare(leaving, "count", 1);
        verify(!pages.sought);
    }

    // A question that belongs to the field is shown there, also after a click.
    function test_sought_here(): void {
        scene("asking", "waiting");
        leaving.clear();
        pages.sought = true;
        pages.begin();
        tryVerify(() => (Hale.Session.current.pending ?? null) !== null);
        wait(100);
        compare(leaving.count, 0);
        compare(pages.at, "request");
    }

    function test_cancel(): void {
        scene("working", "working");
        pages.begin();
        tryVerify(() => (Hale.Session.current.id ?? "") !== "");
        Hale.Session.cancel(Hale.Session.current.id);
        tryVerify(() => Hale.Session.current.state === "cancelled");
        tryCompare(Hale.Session, "phase", "idle");
    }

    // Many times a second there is news, and the entry stays the same one.
    function test_download(): void {
        scene("download", "idle");
        stream.active = true;
        tryVerify(() => stream.events.length > 5);
        const list = findChild(stream, "list"), entry = list.itemAtIndex(0);
        verify(entry);
        compare(entry.event.id, "E0");
        const before = entry.said();
        verify(before.includes("%"), before);
        tryVerify(() => entry.said() !== before);
        compare(list.itemAtIndex(0), entry);
        compare(entry.offer, "stop");
        entry.act();
        tryVerify(() => entry.offer === "retry");
        compare(list.itemAtIndex(0), entry);
    }

    // The sheet opens before it knows how much there is to show, and then has to show its beginning.
    function test_longMorning(): void {
        scene("morning", "idle");
        const sheet = createTemporaryObject(paper, this);
        for (let time = 0; time < 2; ++time) {
            sheet.open();
            tryCompare(sheet, "rise", 1);
            tryCompare(sheet.stream.events, "length", 9);
            tryCompare(sheet, "paperHeight", 680);
            tryCompare(sheet.stream, "height", 680 - sheet.stripPart - 30);
            verify(sheet.stream.mapToItem(null, 0, 0).y >= 30);
            const list = findChild(sheet.stream, "list");
            verify(list.atYBeginning);
            verify(list.interactive);
            // the long one ends inside of its place
            const long = list.itemAtIndex(4);
            verify(long);
            verify(long.implicitHeight < 160, long.implicitHeight);
            verify(long.childrenRect.width <= long.width, long.childrenRect.width);
            sheet.close();
            tryCompare(sheet, "visible", false);
        }
    }

    function test_flow(): void {
        scene("done", "idle");
        let events = null, status = "", changes = 0;
        const count = () => changes += 1;
        Hale.Session.flow(50, 0, list => events = list, name => fail(name));
        tryVerify(() => events !== null);
        verify(events.length > 3);
        verify(events.every((event, i) => i === 0 || event.time <= events[i - 1].time));
        const one = events.find(event => event.undo === "yes");
        verify(one);
        Hale.Session.flowChanged.connect(count);
        Hale.Session.undo(one.id, answer => status = answer, name => fail(name));
        tryVerify(() => status === "ok");
        tryVerify(() => changes > 0);
        Hale.Session.flowChanged.disconnect(count);
        events = null;
        Hale.Session.flow(50, 0, list => events = list, name => fail(name));
        tryVerify(() => events !== null);
        compare(events.find(event => event.id === one.id).state, "undone");
        let refused = "";
        Hale.Session.undo(one.id, () => fail("twice"), name => refused = name);
        tryVerify(() => refused !== "");
    }
}
