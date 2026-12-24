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
check "what was typed is still there" until_ 3 see is "yarim kalan"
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
play Scene asking; sleep 2; shot elsewhere
play Scene off; sleep 1; shot off
play Scene unconfigured; sleep 1; shot setup
