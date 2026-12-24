import QtTest
import org.halelinux.desktop as Hale

// Without the service, as in the first seconds after logging in and after a crash.
TestCase {
    name: "Session"

    function cleanup(): void {
        while (Hale.Session.lookers > 0) {
            Hale.Session.lookAway();
        }
    }

    function test_nothingToShow(): void {
        Hale.Session.current = { id: "7", ask: "eski", state: "done", answer: "" };
        Hale.Session.look();
        verify(Hale.Session.known);
        compare(Hale.Session.current.ask, undefined);
        compare(Hale.Session.phase, "off");
        verify(!Hale.Session.able);
    }

    function test_cutOff(): void {
        Hale.Session.look();
        Hale.Session.current = { id: "7", ask: "bak bakalım", state: "waiting", answer: "", steps: [{ title: "Baktı", state: "done" }, { title: "Dinliyor", state: "working" }], pending: { id: "p" } };
        Hale.Session.refresh();
        compare(Hale.Session.current.state, "failed");
        compare(Hale.Session.current.answer, Hale.Words.interrupted);
        compare(Hale.Session.current.pending, null);
        compare(Hale.Session.current.steps.map(step => step.state).join(), "done,failed");
        compare(Hale.Session.current.ask, "bak bakalım");
    }

    function test_whatIsBeingReadStays(): void {
        Hale.Session.look();
        Hale.Session.current = { id: "7", ask: "bak bakalım", state: "done", answer: "Bitti." };
        Hale.Session.refresh();
        compare(Hale.Session.current.answer, "Bitti.");
    }
}
