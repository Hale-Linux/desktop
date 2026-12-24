import QtQuick
import QtTest
import org.halelinux.desktop as Hale
import "../../plasmoids/org.halelinux.flow/contents/ui" as Flow

Item {
    width: 500
    height: 600

    Component {
        id: maker
        Flow.Entry { width: 460 }
    }
    Flow.Events {
        id: rows
    }
    ListView {
        id: list
        anchors.fill: parent
        model: rows
        delegate: Text {
            required property string text
            height: 40
        }
    }

    TestCase {
        name: "Flow"
        when: windowShown

        function event(values: var): var {
            return Object.assign({ id: "E1", time: 1766534400123, title: { tr: "Bir iş", en: "Something" }, detail: { tr: "", en: "" },
                state: "done", undo: "no", reason: "wifi kopuyor" }, values);
        }

        // What an entry says, without its colours.
        function said(values: var): string {
            const entry = createTemporaryObject(maker, list, { event: event(values) });
            verify(entry);
            return entry.said().replace(/<[^>]*>/g, "");
        }

        function test_sentences_data(): var {
            const tr = text => ({ tr: text, en: "" });
            return [
                { tag: "running", values: { state: "running" }, says: "Sürüyor." },
                { tag: "running with a sentence", values: { state: "running", detail: tr("Sürüyor, harici diske kopyalıyor.") }, says: "Sürüyor, harici diske kopyalıyor." },
                { tag: "download", values: { state: "running", detail: tr("Sürüm 0.3 indiriliyor."), progress: { part: 0.429 } }, says: "Sürüm 0.3 indiriliyor, %42." },
                { tag: "end of a download", values: { state: "running", detail: tr("Sürüm 0.3 indiriliyor."), progress: { part: 0.9999 } }, says: "Sürüm 0.3 indiriliyor, %99." },
                { tag: "nonsense", values: { state: "running", detail: tr("İndiriliyor."), progress: { part: "yarısı" } }, says: "İndiriliyor." },
                { tag: "waiting", values: { state: "waiting", detail: tr("Onayını bekliyor.") }, says: "Onayını bekliyor." },
                { tag: "waiting without a sentence", values: { state: "waiting" }, says: "Onayını bekliyor." },
                { tag: "failed", values: { state: "failed", detail: tr("Ağda görünmüyor.") }, says: "Olmadı. Ağda görünmüyor." },
                { tag: "failed, said twice", values: { state: "failed", detail: tr("Olmadı: ağda görünmüyor.") }, says: "Olmadı. ağda görünmüyor." },
                // the reason is the request, not the cause
                { tag: "failed without a sentence", values: { state: "failed" }, says: "Olmadı." },
                { tag: "refused", values: { state: "refused", detail: tr("Az önce izin vermedin, yeniden sorulmadı.") }, says: "Az önce izin vermedin, yeniden sorulmadı." },
                { tag: "refused without a sentence", values: { state: "refused" }, says: Hale.Words.refused },
                { tag: "marks", values: { detail: tr("a < b & c") }, says: "a &lt; b &amp; c" }
            ];
        }
        function test_sentences(data: var): void {
            compare(said(data.values), data.says);
        }

        function test_offers_data(): var {
            return [
                { tag: "running", values: { state: "running" }, offer: "stop", note: "" },
                { tag: "waiting", values: { state: "waiting" }, offer: "approve", note: "" },
                { tag: "failed", values: { state: "failed" }, offer: "retry", note: "" },
                { tag: "refused", values: { state: "refused" }, offer: "retry", note: "" },
                { tag: "can go back", values: { undo: "yes" }, offer: "undo", note: "" },
                { tag: "cannot", values: {}, offer: "", note: "Geri alınamaz" },
                { tag: "went back", values: { state: "undone", undo: "done" }, offer: "", note: "Geri alındı" },
                { tag: "an answer", values: { undo: "" }, offer: "", note: "" }
            ];
        }
        function test_offers(data: var): void {
            const entry = createTemporaryObject(maker, list, { event: event(data.values) });
            compare(entry.offer, data.offer);
            compare(entry.note, data.note);
        }

        function test_asker_data(): var {
            return [
                { tag: "Memo", asked: { who: "Memo", known: true, path: "" }, says: "" },
                { tag: "the person", asked: { who: "Hale", known: true, path: "" }, says: "" },
                { tag: "an application", asked: { who: "Kup", known: true, path: "" }, says: "İsteyen: Kup" },
                { tag: "only called Memo", asked: { who: "Memo", known: false, path: "/home/deniz/.cache/Memo" }, says: "İsteyen: Memo (tanınmayan program)\n/home/deniz/.cache/Memo" },
                { tag: "nobody vouches", asked: { who: "Memo" }, says: "İsteyen: Memo (tanınmayan program)" },
                { tag: "known, said wrongly", asked: { who: "Memo", known: "true" }, says: "İsteyen: Memo (tanınmayan program)" },
                { tag: "without a name", asked: { path: "/tmp/x" }, says: "İsteyen: tanınmayan bir program\n/tmp/x" },
                { tag: "an old entry", asked: undefined, says: "" },
                { tag: "nonsense", asked: "Memo", says: "" }
            ];
        }
        function test_asker(data: var): void {
            const entry = createTemporaryObject(maker, list, { event: event({ state: "waiting", asked: data.asked }) });
            compare(Hale.Words.askedBy(data.asked), data.says);
            compare(entry.Accessible.name.includes(data.says), true);
            // the line has a place of its own
            const plain = createTemporaryObject(maker, list, { event: event({ state: "waiting" }) });
            compare(entry.implicitHeight > plain.implicitHeight, data.says !== "");
        }

        // Only what changed is drawn again.
        function test_inPlace(): void {
            const one = id => ({ id: id, time: 1, title: id });
            const keys = () => Array.from({ length: rows.count }, (_, i) => rows.get(i).key).join("");
            const take = events => {
                rows.take(events);
                list.forceLayout();
            };
            take([one("a"), one("b"), one("c")]);
            compare(keys(), "abc");
            const first = list.itemAtIndex(0), last = list.itemAtIndex(2);
            verify(first);
            take([Object.assign(one("a"), { time: 2 }), one("b"), one("c")]);
            compare(list.itemAtIndex(0), first);
            verify(first.text.includes('"time":2'));
            take([one("n"), one("a"), one("c"), one("d")]);
            compare(keys(), "nacd");
            compare(list.itemAtIndex(1), first);
            compare(list.itemAtIndex(2), last);
            take([one("c"), one("a")]);
            compare(keys(), "ca");
            take([]);
            compare(rows.count, 0);
        }
    }
}
