import QtTest
import org.halelinux.desktop as Hale

TestCase {
    name: "Ranking"

    // Rows as Plasma 6.8 returns them on a Turkish system, in its order.
    function app(title, detail, deed) {
        return { title: title, detail: detail, group: "Uygulamalar", sum: false, deed: deed === true, bare: false,
            app: "applications:" + title, url: "file:///usr/share/applications/" + title };
    }
    function setting(title, detail) {
        return { title: title, detail: detail, group: "Sistem Ayarları", sum: false, deed: false, bare: false, app: "", url: "file:///kcm_" + title };
    }
    function info(title, detail) {
        return { title: title, detail: detail, group: "Sistem Bilgisi", sum: false, deed: false, bare: true, app: "", url: "" };
    }
    function titles(rows, typed, most) {
        return Hale.Ranking.order(rows, typed, most ?? 7).map(row => row.title);
    }

    readonly property var likeSound: [
        app("Emojiseçer", "Emoji Seçicisi"), app("Sistem Ayarları", "Sistem davranışını ve görünüşünü yapılandırın"),
        app("Sistem Monitörü", "Uygulama ve sistem özkaynak kullanımını izleyin"), app("KCalc", "Bilimsel Hesap Makinesi"),
        info("Ses", "Ses Aygıtı Bilgisi"), setting("Ses", "Ses aygıtlarını ve ses düzeyini yapılandırın")
    ]

    function test_nameBeforeLikeness() {
        const found = Hale.Ranking.order(likeSound, "ses", 7);
        compare(found.map(row => row.group + ": " + row.title).join(), "Sistem Ayarları: Ses,Sistem Bilgisi: Ses");
    }

    // These words lead to the page of Hale Center, before the many pages of KDE.
    function test_look() {
        const own = { title: "Görünüm", detail: "", group: "Ayarlar", app: "applications:c", url: "hale:look", look: true };
        const global = setting("Global Tema", "Global görünüm ve his'i seçin");
        for (const word of ["görünüm", "gorunum", "GÖRÜNÜM", "tema", "varsayılan", "look", "theme", "default", "temalar"]) {
            compare(titles([global, setting("Tema", ""), own], word)[0], "Görünüm", word);
        }
        compare(titles([setting("Tema", ""), own], "tem")[0], "Tema");
        compare(titles([own], "te").length, 0);
        compare(titles([own], "sinema").length, 0);
        compare(titles([own], "tema parkı").length, 0);
    }

    // People type what an application is more often than what it is called.
    function test_kindOfApplication() {
        const calculator = app("KCalc", "Bilimsel Hesap Makinesi"), files = app("Dolphin", "Dosya Yöneticisi"), viewer = app("Okular", "Belge Görüntüleyici");
        const monitor = app("Sistem Monitörü", "Uygulama ve sistem özkaynak kullanımını izleyin");
        const documents = { title: "Belgeler", detail: "", group: "Klasörler", app: "", url: "file:///home/a/Belgeler", own: true };
        compare(titles([setting("Çevrim İçi Hesaplar", ""), setting("Kullanıcılar", "Kullanıcı hesaplarını yönetin"), calculator], "hesap").join(),
            "KCalc,Çevrim İçi Hesaplar,Kullanıcılar");
        compare(titles([setting("Hesap Makinesi", ""), calculator], "hesap makinesi")[0], "Hesap Makinesi");
        compare(titles([setting("Dosya İlişkilendirmeleri", ""), files], "dosya")[0], "Dolphin");
        compare(titles([viewer, documents], "belge").join(), "Belgeler,Okular");
        compare(titles([viewer, documents], "belge görüntüleyici")[0], "Okular");
        // a sentence about an application is not its name
        compare(titles([monitor, setting("Uygulama İzinleri", "")], "uygulama")[0], "Uygulama İzinleri");
    }

    function test_punctuationAndCase() {
        const rows = [info("Ağ Arayüzleri", "Ağ Arayüzleri Bilgisi"), setting("Wi-Fi ve Ağ", "Ağ bağlantılarını düzenleyin")];
        compare(titles(rows, "wifi")[0], "Wi-Fi ve Ağ");
        compare(titles(rows, "WİFİ")[0], "Wi-Fi ve Ağ");
        compare(titles(rows, "wi-fi")[0], "Wi-Fi ve Ağ");
        compare(titles(rows, "ag ve")[0], "Wi-Fi ve Ağ");
    }

    // A wrong letter is forgiven as long as there is nothing better.
    function test_slip() {
        compare(titles([app("Dolphin", "Dosya Yöneticisi")], "dolfin").join(), "Dolphin");
        compare(titles([app("Dolphin", "Dosya Yöneticisi"), setting("Bölge ve Dil", "Dil ve biçimler")], "dil").join(), "Bölge ve Dil");
    }

    // The search of Plasma also finds a likeness in the middle of a word. Enter would open that.
    function test_chance() {
        const camera = app("Spectacle", "Ekran Görüntüsü Yakalama İzlencesi");
        compare(titles([camera], "kira").length, 0);
        compare(titles([camera, app("Kiracı", "")], "kira").join(), "Kiracı");
        compare(titles([camera], "ekan").join(), "Spectacle");
        compare(titles([app("KCalc", "Bilimsel Hesap Makinesi")], "hesp makinesi").join(), "KCalc");
        compare(titles([app("Sistem Ayarları", "")], "ayalar").join(), "Sistem Ayarları");
    }

    function test_store_data() {
        return [
            { tag: "a name", typed: "VLC", want: "apt://vlc" },
            { tag: "with a hyphen", typed: " obs-studio ", want: "apt://obs-studio" },
            { tag: "begins with a figure", typed: "7zip", want: "apt://7zip" },
            { tag: "would be a number of a computer", typed: "1234", want: "" },
            { tag: "one letter", typed: "v", want: "" },
            { tag: "two words", typed: "ses kaydı", want: "" },
            { tag: "letters an address does not take", typed: "müzik", want: "" },
            { tag: "an address", typed: "a/../b", want: "" },
            { tag: "nothing", typed: "", want: "" }
        ];
    }
    function test_store(row) {
        compare(Hale.Ranking.store(row.typed, "title", "group")?.url ?? "", row.want);
    }

    // Keywords are not shown, so such a row cannot be told by its text; it stays, after the better ones.
    function test_keywords() {
        const rows = [app("Firefox", "Web Tarayıcı"), setting("Çevrim İçi Hesaplar", "Google gibi internet hesaplarınızı yapılandırın")];
        compare(titles(rows, "internet").join(), "Çevrim İçi Hesaplar,Firefox");
        compare(titles([rows[0]], "internet").join(), "Firefox");
    }

    // Beside a good row only two of them are shown.
    function test_fewKeywords() {
        const weak = ["Oturum", "Bildirimler", "Uygulama İzinleri", "Açılış Ekranı"].map(title => setting(title, ""));
        compare(titles(weak, "kwx").length, 4);
        compare(titles(weak.concat([setting("Kwx", "")]), "kwx").join(), "Kwx,Oturum,Bildirimler");
    }

    function test_deedsAfterTheirApplication() {
        const rows = [app("Ekran Kaydını Başlat — Spectacle", "", true), app("Spectacle", "Ekran Görüntüsü Yakalama İzlencesi")];
        compare(titles(rows, "ekran")[0], "Spectacle");
        compare(titles(rows, "ekran").length, 2);
    }

    function test_sumFirst() {
        const sum = { title: "40", detail: "", group: "Hesap Makinesi", sum: true, deed: false, bare: true, app: "", url: "" };
        compare(titles([app("12 Angry Men", ""), sum], "12*3+4")[0], "40");
    }

    function test_together() {
        const rows = [app("a1", "x"), setting("a2", "x"), app("a3", "x"), setting("a4", "x")];
        const groups = Hale.Ranking.order(rows, "a", 7).map(row => row.group);
        compare(groups.join(), "Uygulamalar,Uygulamalar,Sistem Ayarları,Sistem Ayarları");
    }

    // One group cannot take the whole list, but nothing stays empty for that.
    function test_shares() {
        const many = Array.from({ length: 9 }, (_, i) => app("not " + i, ""));
        compare(titles(many, "not", 7).length, 7);
        const both = Hale.Ranking.order(many.concat([setting("Notlar", "")]), "not", 7);
        compare(both.length, 7);
        verify(both.some(row => row.title === "Notlar"));
        compare(titles([app("not", ""), app("not", "")], "not").length, 1);
        compare(titles([], "not").length, 0);
    }

    function test_near_data() {
        return [
            { tag: "one wrong letter", typed: "ses", text: "sistem", want: true },
            { tag: "in the middle of a word", typed: "kira", text: "ekran", want: false },
            { tag: "in a later word", typed: "hesp", text: "bilimsel hesap", want: true },
            { tag: "one missing", typed: "fierfox", text: "firefox", want: false },
            { tag: "one too much", typed: "dollphin", text: "dolphin", want: true },
            { tag: "another word", typed: "internet", text: "web tarayici", want: false },
            { tag: "too short to tell", typed: "ab", text: "ac", want: false }
        ];
    }
    function test_near(row) {
        compare(Hale.Ranking.near(row.typed, row.text), row.want);
    }
}
