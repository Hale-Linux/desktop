#!/bin/bash
# Runs inside the sandbox of run.sh, on a message bus of its own: starts the desktop, then plays /scene.sh.
set -uo pipefail
mkdir -p "$HOME"
[[ ! -d /etc/skel ]] || cp -rT /etc/skel "$HOME"
if [[ -d /old-home ]]; then cp -rT --no-preserve=ownership /old-home "$HOME"; chmod -R u+w "$HOME"; fi
mkdir -p "$HOME"/{.config,.local/share,Belgeler,İndirilenler,Resimler}
printf 'XDG_%s_DIR="$HOME/%s"\n' DOCUMENTS Belgeler DOWNLOAD İndirilenler PICTURES Resimler > ~/.config/user-dirs.dirs
if [[ -d /usr/share/plasma/look-and-feel/org.halelinux.gece.desktop && ! -d /old-home ]]; then
    printf '[KDE]\nAutomaticLookAndFeel=false\n' > ~/.config/kdeglobals
fi
[[ $FAKE == none ]] || fake-session -scene "$FAKE" -mood "$MOOD" -lang "$FAKE_LANG" >>/logs/fake.log 2>&1 &
kbuildsycoca6 >/logs/sycoca.log 2>&1
QT_LOGGING_RULES="js.debug=true;kwin_scripting.debug=true" kwin_wayland --virtual --output-count "${OUTPUTS:-1}" --width "$W" --height "$H" --scale "$SCALE" --no-lockscreen --socket test-0 >/logs/kwin.log 2>&1 &
kwin=$!
for _ in {1..80}; do [[ -S $XDG_RUNTIME_DIR/test-0 ]] && break; sleep 0.25; done
[[ -S $XDG_RUNTIME_DIR/test-0 ]] || { echo "NOT OK the window manager did not start"; exit 1; }
export WAYLAND_DISPLAY=test-0
dbus-update-activation-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP QT_QPA_PLATFORM XDG_DATA_DIRS XDG_CONFIG_DIRS LANG
if [[ -z $BARE ]]; then
kded6 >/logs/kded.log 2>&1 &
[[ $MOOD == day && -d /usr/share/plasma/look-and-feel/org.halelinux.gunduz.desktop ]] && plasma-apply-lookandfeel -a org.halelinux.gunduz.desktop >/logs/look.log 2>&1
# The desktop also finds a login service, or it would offer neither sleep nor restart. It stands on a bus of its own.
system=unix:path=$XDG_RUNTIME_DIR/system
LD_LIBRARY_PATH=/usr/lib/test-bus dbus-daemon --session --nofork --nopidfile --address=$system >/logs/system.log 2>&1 &
for _ in {1..20}; do [[ -S $XDG_RUNTIME_DIR/system ]] && break; sleep 0.1; done
DBUS_SYSTEM_BUS_ADDRESS=$system fake-login >>/logs/login.log 2>&1 &
for _ in {1..20}; do grep -q ready /logs/login.log && break; sleep 0.1; done
DBUS_SYSTEM_BUS_ADDRESS=$system plasmashell --no-respawn ${SHELL_PACKAGE:+-p "$SHELL_PACKAGE"} >/logs/plasmashell.log 2>&1 &
shell=$!
fi

# what scenes can use
plasma() { gdbus call --session -d org.kde.plasmashell -o /PlasmaShell -m org.kde.PlasmaShell."$@"; }
script() { plasma evaluateScript "$1"; }
play() { gdbus call --session -d org.halelinux.Session1 -o /org/halelinux/Session1 -m org.halelinux.Fake1."$@" >/dev/null; }
shot() { spectacle -b -n -f -o "/logs/$1.png" >>/logs/spectacle.log 2>&1; [[ -s /logs/$1.png ]] || echo "MISSING picture $1"; }
# The windows of applications, as "class" and "caption" of each on a line.
windows() {
    local id; id=$RANDOM$RANDOM
    echo 'for (const w of workspace.windowList()) { if (w.normalWindow || w.dialog || w.popupWindow || '"${1:-false}"') { print("'$id'", w.resourceClass, "|", w.caption, "|", w.active, "|", w.frameGeometry.x, w.frameGeometry.y, w.frameGeometry.width, w.frameGeometry.height); } }' > /tmp/w$id.js
    local number; number=$(gdbus call --session -d org.kde.KWin -o /Scripting -m org.kde.kwin.Scripting.loadScript /tmp/w$id.js w$id | tr -dc 0-9)
    gdbus call --session -d org.kde.KWin -o /Scripting/Script"$number" -m org.kde.kwin.Script.run >/dev/null; sleep 0.3
    gdbus call --session -d org.kde.KWin -o /Scripting -m org.kde.kwin.Scripting.unloadScript w$id >/dev/null
    sed -n "s/^.*$id //p" /logs/kwin.log
}
# Where something stands in the window that has the keyboard: a program only knows places in its own window.
inside() {
    local id at origin; id=i$RANDOM$RANDOM
    echo "const w = workspace.activeWindow; print('$id', Math.round(w.clientGeometry.x), Math.round(w.clientGeometry.y));" > /tmp/$id.js
    local number; number=$(gdbus call --session -d org.kde.KWin -o /Scripting -m org.kde.kwin.Scripting.loadScript /tmp/$id.js $id | tr -dc 0-9)
    gdbus call --session -d org.kde.KWin -o /Scripting/Script"$number" -m org.kde.kwin.Script.run >/dev/null; sleep 0.3
    origin=$(sed -n "s/^.*$id //p" /logs/kwin.log | tail -1); at=$(see at "$@") || return 1
    echo $((${at% *} + ${origin% *})) $((${at#* } + ${origin#* }))
}
# "see" tells what a screen reader finds; "see at" gives a place on the screen for hands.
listen() { for key in IsEnabled; do
    gdbus call --session -d org.a11y.Bus -o /org/a11y/bus -m org.freedesktop.DBus.Properties.Set org.a11y.Status $key '<true>' >/dev/null
done; }
# until SECONDS COMMAND...: whether it comes true in that time
until_() { local end=$((SECONDS + $1)); shift; while ((SECONDS < end)); do "$@" && return 0; sleep 0.25; done; return 1; }
check() { local text=$1; shift; if "$@"; then echo "ok $text"; else echo "NOT OK $text"; fi; }

[[ -n $BARE ]] || until_ 40 bash -c "gdbus call --session -d org.kde.plasmashell -o /PlasmaShell -m org.kde.PlasmaShell.evaluateScript 'print(panels().length)' 2>/dev/null | grep -q '[1-9]'" || echo "NOT OK there is no panel"
# one pointer stays for the whole session, as on a real computer
hands wait 1000000 >/dev/null 2>&1 &
listen
. /scene.sh
[[ -n $BARE ]] || kill -0 $shell 2>/dev/null || { echo "NOT OK plasmashell stopped"; tail -20 /logs/plasmashell.log; }
kill -0 $kwin 2>/dev/null || echo "NOT OK kwin stopped"
[[ -n $BARE ]] || { kill $shell; sleep 0.5; }
kill $kwin
exit 0
