# Every button of the strip and of the sheets does something: pressed with the pointer, and again with the keys.
say() { [[ $FAKE_LANG == tr ]] && echo "$1" || echo "$2"; }
no() { ! "$@"; }
on() { hands move $(see at "$@") wait 80 click wait "${PAUSE:-600}"; }
called() { grep -q "member=$1" /logs/bus.log; }
told() { grep -q "$1" /logs/fake.log; }
forget() { : > /logs/bus.log; }
runs() { pgrep -f "$1" >/dev/null; }

dbus-monitor --session "type='method_call'" >> /logs/bus.log 2>/dev/null &

APPS=$(say "Bütün uygulamalar" "All apps") BACK=$(say Geri Back) FLOW=$(say Akış Activity) FIELD=$(say "Komut alanı" "Command field")
CLOCK=$(say "Saat ve takvim" "Clock and calendar") TALK=$(say "Memo’yla konuş" "Talk to Memo") SET=$(say "Tarih ve saat ayarları" "Date and time settings")
menu() { see is "$APPS" button; }
panel() { see is "$(say "Resim ekle" "Add a picture")" button; }
month() { see is "$SET" button; }
flow() { see is "$FLOW" heading; }
until_ 25 see is "$FLOW" button; sleep 4

# the strip
on "$FIELD*" button; check "the field opens with a click" until_ 3 menu
menu || { see tree | head -60; return; }
hands press Escape wait 500; check "and closes with Escape" until_ 3 no menu
on "$CLOCK*" button; check "the clock opens the calendar" until_ 3 month; shot calendar
hands press Escape wait 500; check "which closes with Escape" until_ 3 no month
on "$FLOW" button; check "the stream opens with a click" until_ 3 flow; shot stream
hands press Escape wait 500; check "and closes with Escape" until_ 3 no flow
on "$TALK" button; check "the panel opens with a click" until_ 3 panel
on "$TALK" button; check "and closes with another" until_ 3 no panel

# the menu, by pointer
on "$FIELD*" button; on "$APPS" button; check "all apps are listed" until_ 3 see is "$APPS" heading; shot all
on "$BACK" button; check "and back" until_ 3 menu
# some translations have a name of their own for it
CALC=$(see is KCalc button && echo KCalc || echo "K Hesap")
on "$CALC" button; check "an application starts" until_ 6 runs kcalc
check "and the menu goes" until_ 3 no menu
pkill kcalc; sleep 0.5
# The last row, with the pointer and with the keys. It is above the field: up, and there it begins at the left end.
LAST=("$(say Ayarlar Settings)" "$(say Kilitle Lock)" "$(say Uyut Sleep)" "$(say "Oturumu kapat" "Log out")" "$(say "Yeniden başlat" Restart)" "$(say Kapat "Shut down")")
DOES=(settings Lock Suspend promptLogout promptReboot promptShutDown)
did() { case $1 in settings) runs systemsettings ;; Suspend) grep -q suspend /logs/login.log ;; *) called "$1" ;; esac; }
clean() { forget; : > /logs/login.log; pkill -f systemsettings; pkill -f logout-greeter; sleep 0.3; }
for i in "${!LAST[@]}"; do
    clean; hands press Meta wait 900
    [[ $i != 0 ]] || shot menu
    on "${LAST[i]}" button; check "${LAST[i]} with the pointer" until_ 6 did "${DOES[i]}"
    check "and the menu goes" until_ 3 no menu
    clean; hands press Meta wait 900 press Up wait 80
    for ((n = 0; n < i; n++)); do hands press Right wait 60; done
    [[ $i != 5 ]] || shot marked
    hands press Return wait 500; check "${LAST[i]} with the keys" until_ 6 did "${DOES[i]}"
    hands press Escape wait 300
done
clean
# an application with the keys, and a result with both
hands press Meta wait 900 press Down wait 80 press Return wait 500
check "the first application with the keys" until_ 6 runs "dolphin|chromium"
check "and the menu goes" until_ 3 no menu
pkill -f "dolphin|chromium"; sleep 0.5
hands press Meta wait 900 type kcalc wait 1500 press Return wait 500
check "a result with the keys" until_ 6 runs kcalc; pkill kcalc; sleep 0.4
hands press Meta wait 900 type kcalc wait 1500; on "$CALC*" "list item"
check "a result with the pointer" until_ 6 runs kcalc; pkill kcalc; sleep 0.4

# the calendar
on "$CLOCK*" button; on "$(say "Sonraki ay" "Next month")" button; hands press Escape wait 400
on "$CLOCK*" button; forget
on "$SET" button; check "the calendar leads to its settings" until_ 6 runs systemsettings
check "and goes" until_ 3 no month; pkill -f systemsettings; sleep 0.4

# the panel
CHATS=$(say Sohbetler Chats) NEW=$(say "Yeni sohbet" "New chat") LIST=$(say "alışveriş listesi" "shopping list") CLOSE=$(say Kapat Close)
hands press Meta M wait 1200
on "$CHATS" button; check "the chats are a page" until_ 3 see is "$CHATS" heading; shot chats
on "$BACK" button; check "and back" until_ 3 see is "$LIST" heading
on "$CHATS" button; on "$NEW" button; check "a new chat" until_ 3 see is "$NEW" heading; shot empty
on "$(say "Renkleri biraz daha sıcak yap" "Make the colours a little warmer")" button
check "an example is written into the field" until_ 3 grep -q "$(say sıcak warmer)" <(see value "$(say "Memo’ya yaz" "Write to Memo")")
on "$(say Gönder Send)" button; check "and sent with the button" until_ 4 see is "$(say Durdur Stop)" button; shot running
on "$(say Durdur Stop)" button; check "stopped" until_ 5 no see is "$(say Durdur Stop)" button
on "$CHATS" button; on "$LIST*" "list item"; check "another chat" until_ 3 see is "$LIST" heading
on "$(say "Memo’da aç" "Open in Memo")" button; check "the chat in Memo" until_ 3 told "^assistant"
check "and the panel goes" until_ 3 no panel
hands press Meta M wait 1000
on Memo button; shot whom
hands press Escape wait 300
seat() { windows true | grep -E "plasmashell.*\| 0 [0-9]+ [0-9]+ [0-9]+$"; }
for _ in 1 2 3 4; do hands press Meta M wait 500 press Meta M wait 900; ! panel || seat | grep -E "\| 0 0 [0-9]+ $((H - 56))$" >/dev/null || seat; done
on "$CLOSE" button; check "the cross closes it" until_ 3 no panel
play Scene unconfigured; sleep 1; : > /logs/fake.log
hands press Meta M wait 1200; shot setup
on "$(say "Memo’yu kur" "Set up Memo")" button; check "set up" until_ 3 told "^assistant"
check "and the panel goes" until_ 3 no see is "$(say "Memo’yu kur" "Set up Memo")" button
hands press Meta wait 1000; : > /logs/fake.log
shot unset
on "$(say "Memo’yu kur" "Set up Memo")" button; shot explained
on "$(say "Memo’yu kur" "Set up Memo")" button; check "set up from the menu" until_ 3 told "^assistant"
check "and the menu goes" until_ 3 no see is "$(say "Memo’yu kur" "Set up Memo")" button
