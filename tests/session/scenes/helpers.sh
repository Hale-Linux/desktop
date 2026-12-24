# Another assistant than Memo, chosen in the side panel for one chat and as the main one.
say() { [[ $FAKE_LANG == tr ]] && echo "$1" || echo "$2"; }
no() { ! "$@"; }
LIST=$(say "alışveriş listesi" "shopping list") NEW=$(say "Yeni sohbet" "New chat")

until_ 20 see is "$(say Akış Activity)" button; sleep 1
hands press Meta M wait 1200
check "the panel says whom one talks to" until_ 5 see is Memo button
shot begun
hands move $(see at Memo button) click wait 700
check "a click opens the list with Memo in it" until_ 3 see is "Memo*" "list item"
shot list
hands move $(see at "Claude*" "list item") wait 500; shot hover
hands click wait 900
check "somebody else begins a new chat" until_ 3 see is "$NEW" heading
check "and it is said before anything is sent" see is "$(say "Claude ile yeni bir sohbet başlayacak." "A new chat with Claude will begin.")*"
shot chosen
hands type "bir plan yap" press Return wait 1200; shot running
until_ 20 see is "$(say Kopyala Copy)" button
check "the chat stays with Claude" see is Claude button
hands move $(see at "$(say Sohbetler Chats)" button) click wait 700; shot chats
hands press Escape wait 500 press Control N wait 700
check "the next chat is one with Memo again" until_ 3 see is Memo button
hands press Tab press Tab press Tab press Return wait 700; shot keyboard
until_ 1 see is "Claude*" "list item" || hands move $(see at Memo button) click wait 700
hands move $(see at "Claude*" "list item") wait 500
hands move $(see at "$(say "Ana yardımcı yap" "Make this the main one")*" button) click wait 900; shot main
hands press Escape wait 400 press Escape wait 700 press Meta wait 900 type "yarin hava" wait 1200; shot field
check "the field asks the main one" see is "$(say "Claude ile konuş" "Ask Claude"): yarin hava*"
