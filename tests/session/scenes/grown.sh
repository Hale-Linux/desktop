# The screen grows after the login: a window with a virtual machine, a projector, a new monitor. Every
# part of the strip must go on hearing the pointer. Start it with a small screen: -s 1024x768
FLOW=$([[ $FAKE_LANG == tr ]] && echo Akış || echo Activity)
press() { hands move $(see at "$1" button) wait 400 click wait 1200; }
opened() { until_ 8 pgrep -x dolphin >/dev/null; }

until_ 20 see is Dolphin button || echo "NOT OK the applications are missing"
sleep 2
press Dolphin
check "an application of the strip opens" opened
pkill -x dolphin; sleep 1.5

kscreen-doctor output.1.addCustomMode.1880.940.60000.full; sleep 1
kscreen-doctor output.1.mode.2; sleep 3
shot grown
press Dolphin
check "it opens on a screen that has grown" opened
pkill -x dolphin; sleep 1.5
press "$FLOW"
check "the right end hears the pointer too" see is "$FLOW" heading
hands press Escape wait 600

kscreen-doctor output.1.mode.1; sleep 3
press Dolphin
check "and when it is small again" opened
