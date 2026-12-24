# Talking to Memo at the side of the screen, with the keyboard and with the pointer.
say() { [[ $FAKE_LANG == tr ]] && echo "$1" || echo "$2"; }
no() { ! "$@"; }
SEND=$(say Gönder Send) CHATS=$(say Sohbetler Chats) NEW=$(say "Yeni sohbet" "New chat") ADD=$(say "Resim ekle" "Add a picture")
LIST=$(say "alışveriş listesi" "shopping list") WIFI=$(say "Wi-Fi kopuyor" "Wi-Fi drops")
open_() { see is "$ADD" button; }

until_ 20 see is "$(say Akış Activity)" button; sleep 1
hands press Meta M wait 1200
check "Meta+M opens the panel" until_ 5 open_
check "with the last chat" until_ 5 see is "$LIST" heading
shot open
hands type "cay yerine kahve olsun" press Return wait 900
shot running
until_ 20 see is "$(say Kopyala Copy)" button; sleep 1; shot answered
hands type "yarim kalan" press Escape wait 700
check "Escape closes it" until_ 3 no open_
hands press Meta M wait 1200
WRITE=$(say "Memo’ya yaz" "Write to Memo")
check "what was typed is still there" grep -q "yarim kalan" <(see value "$WRITE")
hands press Meta M wait 700
check "Meta+M closes it" until_ 3 no open_
hands move $(see at "$(say "Memo’yla konuş" "Talk to Memo")" button) click wait 1200
check "the word beside the clock opens it" until_ 3 open_
hands move $(see at "$CHATS" button) click wait 700; shot chats
hands move $(see at "$WIFI*" "list item") click wait 900
check "a click changes the chat" until_ 4 see is "$WIFI" heading
hands press Control Tab wait 700
check "and so does Ctrl+Tab" until_ 4 no see is "$WIFI" heading
hands press Control N wait 700
check "Ctrl+N begins a new one" until_ 4 see is "$NEW" heading
shot new
konsole >/dev/null 2>&1 & { command -v alacritty >/dev/null && alacritty >/dev/null 2>&1; } &
sleep 3; check "it stays beside another window" open_
shot beside
hands press Meta M wait 700; hands press Meta M wait 1000
hands move $(see at "$CHATS" button) click wait 700
hands move $(see at "$LIST" "list item" || see at "$LIST*" "list item") click wait 900
play Scene asking; sleep 2; shot asking
check "what Memo asks is answered here" see is "$(say "İzin ver" "Allow")" button
hands move $(see at "$(say "İzin ver" "Allow")" button) click wait 1500
check "and goes on" until_ 5 no see is "$(say "İzin ver" "Allow")" button
until_ 20 see is "$(say Kopyala Copy)" button
wl-copy -t image/png < /logs/new.png & sleep 1
hands move $(see at "$WRITE") click wait 300 press Control V wait 1500; shot pasted
check "a picture is pasted" until_ 5 see is "$(say "Çıkar" "Take out"): hale-picture-1.png"
check "as a real one" cmp -s -n 8 /logs/new.png "$XDG_RUNTIME_DIR/hale-picture-1.png"
for name in open running answered asking; do wl-copy -t image/png < "/logs/$name.png" & sleep 1; hands press Control V wait 1300; done
shot four
check "four are taken" until_ 5 see is "$(say "Çıkar" "Take out"): hale-picture-4.png"
check "a fifth is not" no see is "$(say "Çıkar" "Take out"): hale-picture-5.png"
check "and it is said" see is "$(say "Bir soruya en çok dört resim eklenir." "A question can have four pictures at most.")"
hands move $(see at "$(say "Çıkar" "Take out"): hale-picture-2.png") click wait 600
check "a click takes one out" until_ 5 no see is "$(say "Çıkar" "Take out"): hale-picture-2.png"
hands move $(see at "$WRITE") click wait 200 press Return wait 900; shot sent
check "and goes away with the question" until_ 5 no see is "$(say "Çıkar" "Take out"): hale-picture-1.png"
sleep 5
play Scene off; sleep 1; shot off
play Scene unconfigured; sleep 1; shot setup
