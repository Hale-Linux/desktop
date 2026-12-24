import QtTest
import org.halelinux.desktop as Hale

TestCase {
    name: "Format"

    function test_days() {
        const at = (y, m, d, h) => new Date(y, m, d, h).getTime();
        compare(Hale.Format.daysBetween(at(2026, 11, 23, 23), at(2026, 11, 24, 1)), 1);
        compare(Hale.Format.daysBetween(at(2026, 11, 24, 1), at(2026, 11, 24, 23)), 0);
        compare(Hale.Format.daysBetween(at(2026, 11, 31, 12), at(2027, 0, 2, 12)), 2);
        compare(Hale.Format.dayOf(at(2026, 11, 24, 17)), at(2026, 11, 24, 0));
    }

    function test_weeks() {
        // December 2026 begins on a Tuesday
        const monday = Hale.Format.weeks(2026, 11, 1), sunday = Hale.Format.weeks(2026, 11, 0);
        compare(monday.length, 5);
        compare(monday[0].join(), "0,1,2,3,4,5,6");
        compare(monday[4].join(), "28,29,30,31,0,0,0");
        compare(sunday[0].join(), "0,0,1,2,3,4,5");
        compare(Hale.Format.weeks(2027, 1, 1).length, 4); // February 2027 fills four weeks exactly
        const days = Hale.Format.weeks(2028, 1, 1).reduce((all, row) => all.concat(row), []).filter(day => day > 0);
        compare(days.length, 29);
    }

    function test_dayMonthPattern_data() {
        return [
            { tag: "tr", long: "d MMMM yyyy dddd", want: "d MMMM", day: "d MMMM dddd" },
            { tag: "en_US", long: "dddd, MMMM d, yyyy", want: "MMMM d", day: "dddd, MMMM d" },
            { tag: "quoted", long: "dddd, d 'de' MMMM 'de' yyyy", want: "d MMMM", day: "dddd, d MMMM" }
        ];
    }
    function test_dayMonthPattern(row) {
        compare(Hale.Format.dayMonthPattern(row.long), row.want);
        compare(Hale.Format.dayPattern(row.long), row.day);
    }

    function test_sentence_data() {
        return [
            { tag: "one word", text: "dolphin", want: false },
            { tag: "two words", text: "sistem ayarları", want: false },
            { tag: "three words", text: "bana belgeleri bul", want: true },
            { tag: "question", text: "hava nasıl?", want: true },
            { tag: "only the mark", text: "?", want: false },
            { tag: "spaces", text: "   iki   kelime  ", want: false },
            { tag: "nothing", text: "", want: false }
        ];
    }
    function test_sentence(row) {
        compare(Hale.Format.isSentence(row.text), row.want);
    }

    function test_names() {
        verify(Hale.Format.namesApplication("ışık", "Işık Ayarı"));
        verify(Hale.Format.namesApplication("isik", "Işık Ayarı"));
        verify(Hale.Format.namesApplication("AYAR", "Sistem Ayarları"));
        verify(Hale.Format.namesApplication("kesfet", "Keşfet"));
        verify(!Hale.Format.namesApplication("ayar", "Hesaplayıcı"));
        verify(!Hale.Format.namesApplication("", "Dolphin"));
    }

    // What Enter does before anybody touched the arrow keys.
    function test_firstMark_data() {
        return [
            { tag: "an application", typed: "dol", count: 4, first: "Dolphin", want: 0 },
            { tag: "a sentence", typed: "wifi sürekli kopuyor", count: 3, first: "", want: 3 },
            { tag: "a question", typed: "kaç dosya?", count: 2, first: "Dosya Arama", want: 2 },
            { tag: "a long name of an application", typed: "kde bölüntü yöneticisi", count: 2, first: "KDE Bölüntü Yöneticisi", want: 0 },
            { tag: "a file", typed: "aidat dekontu", count: 1, first: "", want: 0 },
            { tag: "nothing found", typed: "qwx", count: 0, first: "", want: 0 }
        ];
    }
    function test_firstMark(row) {
        compare(Hale.Format.firstMark(row.typed, row.count, row.first), row.want);
    }

    // Three columns: two rows of applications, a request over the whole width, a row of words.
    readonly property var boxes: [
        Qt.rect(176, 0, 180, 40), Qt.rect(356, 0, 180, 40), Qt.rect(536, 0, 180, 40),
        Qt.rect(176, 40, 180, 40), Qt.rect(356, 40, 180, 40),
        Qt.rect(0, 100, 716, 40),
        Qt.rect(0, 345, 134, 27), Qt.rect(158, 345, 50, 27), Qt.rect(546, 345, 40, 27), Qt.rect(610, 345, 106, 27)
    ]
    function test_nearest_data() {
        return [
            { tag: "right", from: 0, dx: 1, dy: 0, want: 1 },
            { tag: "right at the end of a row", from: 2, dx: 1, dy: 0, want: 3 },
            { tag: "left at the start of a row", from: 3, dx: -1, dy: 0, want: 2 },
            { tag: "down", from: 1, dx: 0, dy: 1, want: 4 },
            { tag: "down to a shorter row", from: 2, dx: 0, dy: 1, want: 4 },
            { tag: "down to the wide row", from: 4, dx: 0, dy: 1, want: 5 },
            { tag: "down to the words", from: 5, dx: 0, dy: 1, want: 6 },
            { tag: "up from the words", from: 9, dx: 0, dy: -1, want: 5 },
            { tag: "up at the top", from: 1, dx: 0, dy: -1, want: -1 },
            { tag: "left at the very start", from: 0, dx: -1, dy: 0, want: -1 },
            { tag: "right at the very end", from: 9, dx: 1, dy: 0, want: -1 }
        ];
    }
    function test_nearest(row) {
        compare(Hale.Format.nearest(boxes, boxes[row.from], row.dx, row.dy), row.want);
    }
    function test_nearestFromOutside() {
        compare(Hale.Format.nearest(boxes, Qt.rect(0, 1400, 1, 1), 0, -1), 6);
        compare(Hale.Format.nearest(boxes, Qt.rect(0, -1000, 1, 1), 0, 1), 0);
        compare(Hale.Format.nearest([], Qt.rect(0, 0, 1, 1), 0, 1), -1);
    }

    // The sheet is as high as what was found, and does not jump while one types.
    function test_room(): void {
        const most = 380;
        compare(Hale.Format.room(most, 40, most, false), most); // the first letter, nothing is known yet
        compare(Hale.Format.room(most, 40, most, true), 40);
        compare(Hale.Format.room(40, 181, most, false), 181); // more was found
        compare(Hale.Format.room(181, 101, most, false), 181); // and less, while others still look
        compare(Hale.Format.room(181, 101, most, true), 101);
        compare(Hale.Format.room(101, 900, most, true), most);
        compare(Hale.Format.room(900, 40, most, false), most); // a smaller screen
    }

    function test_parse() {
        compare(Hale.Format.parse('{"a":1}', {}).a, 1);
        compare(Hale.Format.parse('[1,2]', []).length, 2);
        compare(JSON.stringify(Hale.Format.parse('[1,2]', {})), "{}");
        compare(JSON.stringify(Hale.Format.parse('null', {})), "{}");
        compare(Hale.Format.parse('{broken', []).length, 0);
    }

    function test_drawnByProcessor_data(): var {
        return [
            { tag: "virtual machine", says: "Compositing\n===\nOpenGL vendor string: Mesa\nOpenGL renderer string: llvmpipe (LLVM 23.1.6, 256 bits)\nDriver: LLVMpipe\n", slow: true },
            { tag: "old fallback", says: "OpenGL renderer string: Software Rasterizer\n", slow: true },
            { tag: "card", says: "OpenGL renderer string: AMD Radeon 780M Graphics (radeonsi, phoenix, LLVM 23.1.6, DRM 3.64)\n", slow: false },
            { tag: "card of the host", says: "OpenGL renderer string: virgl (Mesa Intel(R) UHD Graphics 620)\nVirtual Machine:  yes\n", slow: false },
            { tag: "only mentioned", says: "a window called llvmpipe\nOpenGL renderer string: Mesa Intel(R) Iris(R) Xe\n", slow: false },
            { tag: "nothing", says: undefined, slow: false }
        ];
    }
    function test_drawnByProcessor(data: var): void {
        compare(Hale.Format.drawnByProcessor(data.says), data.slow);
    }

    function test_onward_data() {
        return [
            { tag: "devam", want: "alone" }, { tag: " Continue ", want: "alone" }, { tag: "devam: süt de ekle", want: "with" },
            { tag: "devam et", want: "with" }, { tag: "devamı nerede", want: "" }, { tag: "continues", want: "" },
            { tag: "nasıl devam", want: "" }, { tag: "", want: "" }
        ];
    }
    function test_onward(row) {
        compare(Hale.Format.onward(row.tag), row.want);
    }

    function test_picturePath_data() {
        return [
            { tag: "file:///home/a/ekran%20g%C3%B6r%C3%BCnt%C3%BCs%C3%BC.PNG", want: "/home/a/ekran görüntüsü.PNG" },
            { tag: "file:///a.jpeg", want: "/a.jpeg" }, { tag: "file:///a.pdf", want: "" }, { tag: "file:///a%ZZ.png", want: "" },
            { tag: "file://other/a.png", want: "" }, { tag: "https://example.org/a.png", want: "" }, { tag: "", want: "" }
        ];
    }
    function test_picturePath(row) {
        compare(Hale.Format.picturePath(row.tag), row.want);
    }

    function test_clock() {
        const at = new Date(2026, 11, 24, 17, 5), tr = Qt.locale("tr_TR"), en = Qt.locale("en_US");
        compare(Hale.Format.clock(at, "24h", false, en), "17:05");
        compare(Hale.Format.clock(at, "12h", false, en), "5:05 PM");
        compare(Hale.Format.clock(at, "", false, tr), "17:05");
        compare(Hale.Format.clock(at, "24h", true, tr), "17:05   24 Ara Per");
        compare(Hale.Format.clock(at, "24h", true, en), "17:05   Thu, Dec 24");
    }

    function test_ago() {
        const now = new Date(2026, 11, 24, 0, 30).getTime(), tr = Qt.locale("tr_TR"), en = Qt.locale("en_US");
        const ago = (y, m, d, h, l) => Hale.Format.ago(new Date(y, m, d, h).getTime(), now, l, "Dün");
        compare(ago(2026, 11, 24, 0, tr), "00:00");
        compare(ago(2026, 11, 23, 23, tr), "Dün");
        compare(ago(2026, 11, 3, 9, tr), "3 Ara");
        compare(ago(2025, 11, 3, 9, en), "Dec 3 2025");
        compare(Hale.Format.ago(0, now, tr, "Dün"), "");
    }
}
