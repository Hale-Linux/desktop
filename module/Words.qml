/*
    What the desktop says. Turkish and English are written separately, not translated.
*/
pragma Singleton

import QtQuick

QtObject {
    id: words

    // The language of the interface, which can differ from the one for dates and numbers.
    readonly property bool turkish: {
        const languages = Qt.locale().uiLanguages;
        return languages.length > 0 && String(languages[0]).startsWith("tr");
    }

    function say(tr: string, en: string): string {
        return turkish ? tr : en;
    }

    // Services hand out both languages: {"tr": "…", "en": "…"}
    function pick(both: var): string {
        if (typeof both === "string") {
            return both;
        }
        if (!both || typeof both !== "object") {
            return "";
        }
        return String((turkish ? both.tr : both.en) || both.tr || both.en || "");
    }

    // the ring
    readonly property string ready: say("Hazır", "Ready")
    readonly property string working: say("Çalışıyor", "Working")
    readonly property string waiting: say("Onayını bekliyor", "Waiting for you")
    readonly property string failed: say("Olmadı", "Didn’t work")

    // the field
    readonly property string field: say("Komut alanı", "Command field")
    readonly property string hint: say("Uygulama aç, dosya bul ya da Memo’dan iste", "Open an app, find a file or ask Memo")
    readonly property string hintAlone: say("Uygulama aç ya da dosya bul", "Open an app or find a file")
    readonly property string hintShort: say("Ara ya da iste", "Search or ask")

    // start view
    readonly property string pinned: say("Sabitlediklerin", "Pinned")
    readonly property string often: say("Sık açtıkların", "Used often")
    readonly property string allApps: say("Bütün uygulamalar", "All apps")
    readonly property string settings: say("Ayarlar", "Settings")
    readonly property string looks: say("Görünüm", "Look")
    readonly property string looksDetail: say("Hazır tasarımlar ve Hale’nin kendi görünümü", "Ready designs, and the look of Hale itself")
    readonly property string lock: say("Kilitle", "Lock")
    readonly property string sleep: say("Uyut", "Sleep")
    readonly property string logOut: say("Oturumu kapat", "Log out")
    readonly property string restart: say("Yeniden başlat", "Restart")
    readonly property string shutDown: say("Kapat", "Shut down")
    readonly property string back: say("Geri", "Back")

    // results
    function askFor(text: string): string {
        return say("Memo’dan iste: %1", "Ask Memo: %1").arg(text);
    }
    // the same when another assistant is the main one
    function askOther(name: string, text: string): string {
        return say("%1 ile konuş: %2", "Ask %1: %2").arg(name).arg(text);
    }
    readonly property string folders: say("Klasörler", "Folders")
    readonly property string store: say("Keşfet", "Discover")
    function inStore(text: string): string {
        return say("Yeni bir uygulama ara: ", "Look for a new app: ") + text;
    }
    readonly property string askMemo: say("Memo’dan iste", "Ask Memo")
    readonly property string open: say("Aç", "Open")
    readonly property string ask: say("İste", "Ask")
    readonly property string copy: say("Kopyala", "Copy")
    readonly property string doIt: say("Yap", "Do it")
    readonly property string show: say("Göster", "Show")
    readonly property string enter: "Enter"
    readonly property string searching: say("Aranıyor", "Searching")
    readonly property string memoBusy: say("Memo şu an başka bir iş yapıyor", "Memo is busy with something else")
    readonly property string toMemo: say("Ona dön", "Go to it")
    readonly property string nothing: say("Bu adla bir uygulama ya da dosya yok.", "No app or file has this name.")

    // applications
    readonly property string newWindow: say("Yeni pencere", "New window")
    readonly property string keep: say("Çizgide tut", "Keep on the line")
    readonly property string drop: say("Çizgiden kaldır", "Remove from the line")
    readonly property string pin: say("Sabitle", "Pin")
    readonly property string unpin: say("Sabitlemeyi kaldır", "Unpin")
    readonly property string close: say("Kapat", "Close")
    readonly property string closeAll: say("Bütün pencerelerini kapat", "Close all its windows")
    readonly property string minimize: say("Küçült", "Minimize")
    readonly property string running: say("açık", "running")

    // a request
    readonly property string stop: say("Durdur", "Stop")
    readonly property string undo: say("Geri al", "Undo")
    readonly property string undoing: say("Geri alınıyor", "Undoing")
    readonly property string undone: say("Geri alındı", "Undone")
    readonly property string retry: say("Yeniden dene", "Try again")
    readonly property string giveUp: say("Vazgeç", "Cancel")
    readonly property string inMemo: say("Memo’da aç", "Open in Memo")
    readonly property string thinking: say("Düşünüyor", "Thinking")

    // what became of the last request
    function outcome(state: string): string {
        return state === "done" ? say("Bitti", "Done")
            : state === "failed" ? say("Olmadı", "Didn’t work")
            : state === "cancelled" ? say("Durduruldu", "Stopped") : "";
    }

    readonly property string proposal: say("Memo bir şey yapmak için onayını istiyor", "Memo needs your approval to go on")
    readonly property string approveOn: say("Sistem ekranında onayla", "Approve on the system screen")
    readonly property string openApproval: say("Ekranı aç", "Open the screen")
    readonly property string allow: say("İzin ver", "Allow")
    readonly property string next: say("Başka bir şey iste", "Ask for something else")
    readonly property string notPassed: say("Memo’ya iletilemedi. Birazdan yeniden dene.", "This did not reach Memo. Try again in a moment.")

    // chats
    readonly property string newChat: say("Yeni sohbet", "New chat")
    readonly property string lastChat: say("Son sohbete devam", "Go on with the last chat")
    function goesOn(title: string): string {
        return title === "" ? lastChat : say("Devam: ", "Go on: ") + title;
    }
    // the side panel
    readonly property string talk: say("Memo’yla konuş", "Talk to Memo")
    readonly property string chats: say("Sohbetler", "Chats")
    readonly property string lastChats: say("Son sohbetler", "Last chats")
    readonly property string noChats: say("Henüz bir sohbet yok.", "There are no chats yet.")
    readonly property string reading: say("Okunuyor", "Reading")
    readonly property string you: say("Sen", "You")
    readonly property string copied: say("Kopyalandı", "Copied")
    readonly property string remove: say("Sil", "Delete")
    readonly property string surelyDelete: say("Kalıcı olarak sil", "Delete for good")
    readonly property string fewer: say("Adımları gizle", "Hide the steps")
    function didSteps(count: int): string {
        return turkish ? count + " adımda yaptı" : count === 1 ? "Done in 1 step" : "Done in " + count + " steps";
    }
    readonly property string writeToMemo: say("Memo’ya yaz", "Write to Memo")
    readonly property string goOnWriting: say("Devam et", "Go on")
    readonly property string send: say("Gönder", "Send")
    readonly property string picture: say("Resim", "Picture")
    readonly property string pictures: say("Resimler", "Pictures")
    readonly property string addPicture: say("Resim ekle", "Add a picture")
    readonly property string choosePicture: say("Resim seç", "Choose a picture")
    readonly property string takeOut: say("Çıkar", "Take out")
    readonly property string dropHere: say("Resmi buraya bırak", "Drop the picture here")
    readonly property string fourPictures: say("Bir soruya en çok dört resim eklenir.", "A question can have four pictures at most.")
    readonly property string badPicture: say("Bu resim alınamadı. PNG, JPEG ya da WebP olmalı, en çok 20 MB.", "This picture could not be taken. It has to be PNG, JPEG or WebP, 20 MB at most.")
    readonly property string badPictures: say("Resimlerden biri alınamadı. Hepsi PNG, JPEG ya da WebP olmalı, her biri en çok 20 MB.",
        "One of the pictures could not be taken. All have to be PNG, JPEG or WebP, 20 MB each at most.")
    readonly property string chatGone: say("Bu sohbet artık yok.", "This chat is gone.")
    readonly property string memoNotReady: say("Memo henüz hazır değil. Birazdan yeniden dene.", "Memo is not ready yet. Try again in a moment.")
    // other assistants beside Memo; their names get no endings, because those depend on the sound
    function writeTo(id: string, name: string): string {
        return id === "memo" && name === "Memo" ? writeToMemo : say("%1 ile konuş", "Write to %1").arg(name);
    }
    readonly property string whom: say("Kiminle konuşacağını seç", "Choose whom to talk to")
    readonly property string mainOne: say("Ana yardımcı", "Main assistant")
    readonly property string makeMain: say("Ana yardımcı yap", "Make this the main one")
    readonly property string signIn: say("Giriş yap", "Sign in")
    readonly property string notThere: say("Şu an yok", "Not there now")
    function goneSentence(name: string): string {
        return say("%1 şu an yok. Listeden başka birini seç.", "%1 is not there now. Choose another one from the list.").arg(name);
    }
    readonly property string notInstalled: say("Kurulu değil, kur", "Not installed, set it up")
    readonly property string otherBeginsNew: say("Başkasını seçersen yeni bir sohbet başlar.", "Choosing another one begins a new chat.")
    function newWith(name: string): string {
        return say("%1 ile yeni bir sohbet başlayacak.", "A new chat with %1 will begin.").arg(name);
    }
    function wordsGoTo(name: string, company: string): string {
        return company === "" ? say("Yazdıkların %1 hizmetini sunan şirkete gider.", "What you write goes to the company behind %1.").arg(name)
            : say("%1 ile yazdıkların şu şirkete gider: %2.", "What you write to %1 goes to %2.").arg(name).arg(company);
    }
    function notReady(name: string): string {
        return say("%1 şu an kullanılamıyor. Listeden hazırlayabilir ya da başkasını seçebilirsin.",
            "%1 cannot be used right now. You can set it up from the list or choose another one.").arg(name);
    }
    readonly property string whatToDo: say("Ne yapalım?", "What shall we do?")
    readonly property string howToBegin: say("Aklındakini yaz, bir resim bırak ya da bir örnekle başla.", "Write what you have in mind, drop a picture or begin with an example.")
    readonly property string likeScreenshot: say("Masaüstümü bir ekran görüntüsüne benzet", "Make my desktop look like a screenshot")
    readonly property string likeThis: say("Masaüstümü bu resme benzet.", "Make my desktop look like this picture.")
    readonly property var ideas: [
        { drawing: "sliders", text: say("Renkleri biraz daha sıcak yap", "Make the colours a little warmer") },
        { drawing: "folder", text: say("İndirilenler klasörümü düzenle", "Tidy up my downloads folder") },
        { drawing: "pulse", text: say("Bilgisayarım neden yavaş, bir bak", "See why my computer is slow") }
    ]
    readonly property string changeChat: say("Değiştirmek için tıkla", "Click to change")

    // Memo is missing
    readonly property string setUp: say("Memo’yu kur", "Set up Memo")
    readonly property string notOpened: say("Memo’nun penceresi açılamadı. Yeniden dene, yine olmazsa bilgisayarı yeniden başlat.", "Memo’s window did not open. Try again, and if it still does not, restart the computer.")
    readonly property string interrupted: say("Memo bu iş bitmeden durdu. Yeniden deneyebilirsin.", "Memo stopped before this was done. You can try again.")
    readonly property string setUpTitle: say("Memo henüz kurulmadı", "Memo is not set up yet")
    readonly property string setUpText: say("Kurulunca buraya yazdıklarını anlayıp yapar: ayarları değiştirir, dosyaları düzenler, soruları yanıtlar. Ücretsiz kullanabilir, kendi anahtarını girebilir ya da yalnızca bu bilgisayarda çalışan bir model seçebilirsin.",
        "Once it is, it understands what you write here and does it: changes settings, sorts files, answers questions. You can use it for free, bring your own key, or choose a model that runs only on this computer.")
    readonly property string setUpShort: say("Henüz kurulmadı. Kurunca yazdıklarını anlayıp yapar.", "Not set up yet. Once it is, it does what you write.")
    readonly property string absentShort: say("Şu an çalışmıyor. Uygulamalar ve dosyalar her zamanki gibi açılır.", "Not running. Apps and files open as usual.")
    readonly property string absentTitle: say("Memo şu an çalışmıyor", "Memo is not running")
    readonly property string absentText: say("Uygulama açmak ve dosya bulmak her zamanki gibi sürüyor. Memo birazdan kendiliğinden döner; dönmezse bilgisayarı yeniden başlat.",
        "Opening apps and finding files still works. Memo should return by itself in a moment; if it does not, restart the computer.")

    // the stream
    readonly property string flow: say("Akış", "Activity")
    readonly property string cannotUndo: say("Geri alınamaz", "Can’t be undone")
    readonly property string runs: say("Sürüyor", "In progress")
    // never a hundred before it is done
    function percent(part: real): string {
        const n = Math.floor(Math.max(0, Math.min(0.99, part)) * 100 + 1e-6);
        return say("%" + n, n + "%");
    }
    readonly property string waitsForYou: say("Onayını bekliyor", "Waiting for you")
    readonly property string refused: say("Onaylamadın, hiçbir şey değişmedi.", "You said no, so nothing changed.")
    readonly property string toApproval: say("Onaya git", "Go to approval")
    // Who wants something, as `asked` of contract 3.4; "" for Memo and for the person. A program can
    // call itself anything: without the word of haled its name is only that of a file.
    function askedBy(asked: var): string {
        if (!asked || typeof asked !== "object") {
            return "";
        }
        const who = String(asked.who ?? ""), path = String(asked.path ?? "");
        if (asked.known === true) {
            return ["", "Memo", "Hale", "Terminal (hale)"].includes(who) ? "" : say("İsteyen: ", "Asked by: ") + who;
        }
        return say("İsteyen: ", "Asked by: ") + (who === "" ? say("tanınmayan bir program", "an unknown program")
            : who + say(" (tanınmayan program)", " (unknown program)")) + (path === "" ? "" : "\n" + path);
    }
    readonly property string flowEmpty: say("Bugün henüz bir şey olmadı", "Nothing has happened today")
    readonly property string flowEmptyText: say("Memo bir iş yapınca ya da sistemde bir şey değişince burada görünür. Geri alınabilenler buradan tek tıkla geri alınır.",
        "Whatever Memo does and whatever changes in the system appears here. What can be undone is undone here with one click.")
    readonly property string flowAbsent: say("Akış şu an okunamıyor", "The activity cannot be read right now")
    readonly property string flowAbsentText: say("Kaydı tutan bölüm yanıt vermiyor. Olanlar yine de kaydediliyor; sürerse bilgisayarı yeniden başlat.",
        "The part that keeps the record does not answer. Things are still being recorded; if this lasts, restart the computer.")
    readonly property string notUndone: say("Geri alınamadı.", "Could not be undone.")
    readonly property string notRetried: say("Yeniden denenemedi.", "Could not try again.")
    readonly property string asBefore: say("Bir şey değişmedi, birazdan yeniden dene.", "Nothing changed, try again in a moment.")
    readonly property string today: say("Bugün", "Today")
    readonly property string yesterday: say("Dün", "Yesterday")

    // the clock
    readonly property string calendar: say("Takvim", "Calendar")
    readonly property string clock: say("Saat ve takvim", "Clock and calendar")
    readonly property string toToday: say("Bugüne dön", "Back to today")
    readonly property string clockSettings: say("Tarih ve saat ayarları", "Date and time settings")
    readonly property string earlier: say("Önceki ay", "Previous month")
    readonly property string later: say("Sonraki ay", "Next month")
}
