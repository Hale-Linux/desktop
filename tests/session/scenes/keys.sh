# The keys of a new person, from the first moment on, pressed as a keyboard presses them.
FLOW=$([[ $FAKE_LANG == tr ]] && echo Akış || echo Activity) APPS=$([[ $FAKE_LANG == tr ]] && echo "Bütün uygulamalar" || echo "All apps")
field() { see is "$APPS" button; }
no() { ! "$@"; }

until_ 20 see is "$FLOW" button
hands press Meta
check "Meta alone opens the field as soon as there is a strip" until_ 6 field
hands press Meta wait 700
check "and closes it again" until_ 3 no field
sleep 5
hands press Meta wait 700
check "it does so later as well" until_ 3 field
hands press Escape wait 700
hands press Alt F1 wait 700
check "Alt+F1 too" until_ 3 field
hands press Escape wait 700
hands press Alt Space wait 700
check "Alt+Space too" until_ 5 field
hands press Escape wait 700
hands press Meta A wait 700
check "Meta+A opens the stream, not the field" see is "$FLOW" heading
check "without the field" no field
hands press Escape wait 700
konsole >/dev/null 2>&1 || true &
{ command -v alacritty >/dev/null && alacritty >/dev/null 2>&1; } &
sleep 3
hands press Meta wait 900
check "Meta works while another window has the keyboard" until_ 3 field
hands press Escape wait 700
kscreen-doctor output.1.addCustomMode.1600.900.60000.full; sleep 1; kscreen-doctor output.1.mode.2; sleep 3
hands press Meta wait 900
check "and after the screen has changed" until_ 3 field
