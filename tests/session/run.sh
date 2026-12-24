#!/bin/bash
# Starts Plasma without a screen as a new person, plays a scene in it and says whether it went as it should.
#
# usage: run.sh [-w] [-s WIDTHxHEIGHT] [-x SCALE] [-l tr|en|de|fr] [-m night|day] [-f SCENE] [-r ROOT] [-b TREE]... [-H HOME] [-o DIR] SCENE...
#   -w  only the window manager, without the shell of Plasma
#   -f  scene of fake-session, "none" for a session without the service
#   -r  an unpacked system to use instead of the one of this computer, for example the image of Hale
#   -b  tree with more of Hale in it, for pictures as people see them: what brand and theme install with DESTDIR
#   -H  directory to take the person's home from, for somebody who is not new
#   -o  where pictures and logs go, default build/session
#   SCENE  a file in tests/session/scenes without its .sh, or the path of another script
#
# It runs in a sandbox of its own: with an empty home, without network and without the services of
# this computer, over which the build of this repository is laid. Nothing outside is changed.
set -euo pipefail
here=$(dirname "$(realpath "$0")") repo=$(realpath "$(dirname "$0")/../..")
usage() { sed -n '2,/^set/{/^#/s/^# \?//p}' "$0" >&2; exit 64; }
size=1920x1080 scale=1 lang=tr mood=night fake=idle root= out=$repo/build/session home= trees=()
bare=
while getopts ws:x:l:m:f:r:b:H:o: opt; do case $opt in
    w) bare=yes ;;
    s) [[ $OPTARG =~ ^[0-9]{3,4}x[0-9]{3,4}$ ]] || usage; size=$OPTARG ;;
    x) scale=$OPTARG ;; l) lang=$OPTARG ;; m) mood=$OPTARG ;; f) fake=$OPTARG ;;
    r) root=$(realpath "$OPTARG") ;; b) trees+=("$(realpath "$OPTARG")") ;; H) home=$(realpath "$OPTARG") ;; o) out=$(realpath -m "$OPTARG") ;; *) usage ;;
esac; done
shift $((OPTIND - 1))
(($#)) && [[ $lang =~ ^(tr|en|de|fr)$ ]] && [[ $mood == night || $mood == day ]] || usage
for tool in "$(command -v bwrap || echo bwrap)" "$(command -v dbus-daemon || echo dbus-daemon)" "$root/usr/bin/kwin_wayland" "$root/usr/bin/plasmashell"; do
    [[ -x $tool ]] || { echo "run.sh: $tool is missing, the session was NOT tested" >&2; exit 77; }
done

work=$(mktemp -d)
trap 'chmod -R u+rwX "$work"; rm -rf "$work"' EXIT
mkdir -p "$work/bin" "$out"
(cd "$repo" && CGO_ENABLED=0 go build -o "$work/bin/" ./tests/hands ./tests/see ./tests/fake-session ./tests/fake-login ./tests/offers)
# Where this computer keeps QML modules can differ from the place in the image.
qml=lib64/qt6/qml
[[ -L $root/usr/lib64 ]] && qml=lib/qt6/qml
lay() {
    [[ ! -d $1/lib64/qt6/qml ]] || { mkdir -p "$work/tree/$qml" && cp -r "$1/lib64/qt6/qml/." "$work/tree/$qml/"; }
    for part in share lib libexec; do [[ ! -d $1/$part ]] || { mkdir -p "$work/tree/$part" && cp -r "$1/$part/." "$work/tree/$part/"; }; done
}
mkdir -p "$work/tree" "$work/etc"
for tree in "${trees[@]}"; do
    lay "$tree/usr"
    [[ ! -d $tree/etc ]] || cp -r "$tree/etc/." "$work/etc/"
done
lay "$repo/build/root"

# The person exists only in here.
{ grep -v ':1000:' "$root/etc/passwd"; echo "deniz:x:1000:1000:Deniz Kaya:/home/deniz:/bin/bash"; } > "$work/etc/passwd"
{ grep -v ':1000:' "$root/etc/group"; echo "deniz:x:1000:"; } > "$work/etc/group"
# There is no Bluetooth in the sandbox: its helper would end at once and be started again, twenty times a second.
# The other one is what systemd does in a real session, see systemd/plasma-krunner.service.d.
mkdir -p "$work/tree/share/dbus-1/services"
printf '[D-BUS Service]\nName=%s\nExec=%s\n' org.bluez.obex /bin/false > "$work/tree/share/dbus-1/services/org.bluez.obex.service"
printf '[D-BUS Service]\nName=%s\nExec=%s\n' org.kde.krunner /usr/libexec/hale-field > "$work/tree/share/dbus-1/services/org.kde.krunner.service"

# The image has no message bus that starts without systemd, so it gets the one of this computer.
bus=(dbus-run-session --)
if [[ ! -x $root/usr/bin/dbus-run-session ]]; then
    mkdir -p "$work/tree/bin" "$work/tree/lib/test-bus"
    cp /usr/bin/dbus-daemon /usr/bin/dbus-run-session "$work/tree/bin/"
    cp -L "$(ldconfig -p | awk '/libdbus-1.so.3 .*x86-64/ { print $NF; exit }')" "$work/tree/lib/test-bus/"
    bus=(env LD_LIBRARY_PATH=/usr/lib/test-bus dbus-run-session -- env -u LD_LIBRARY_PATH)
fi

locale=tr_TR.UTF-8
# Hale speaks Turkish and English. With another language Plasma and the names of applications speak it, and Hale English.
case $lang in en) locale=en_US.UTF-8 ;; de) locale=de_DE.UTF-8 lang=en ;; fr) locale=fr_FR.UTF-8 lang=en ;; esac
sandbox=(--unshare-all --die-with-parent --new-session
    --overlay-src "$root/usr" --overlay-src "$work/tree" --tmp-overlay /usr --overlay-src "$root/etc" --overlay-src "$work/etc" --ro-overlay /etc --ro-bind /sys /sys --dev-bind /dev /dev --proc /proc
    --tmpfs /tmp --tmpfs /run --tmpfs /home --tmpfs /var --tmpfs /dev/shm --ro-bind-try /var/cache/fontconfig /var/cache/fontconfig
    --dir /run/user/1000 --chmod 0700 /run/user/1000 --dir /var/tmp
    --ro-bind "$here" /scenes --ro-bind "$work/bin" /tools --ro-bind "$repo/widgets" /src/widgets --ro-bind "$repo/tests/widgets" /src/tests/widgets
    --uid 1000 --gid 1000 --hostname hale
    --clearenv --setenv PATH /tools:/usr/bin:/usr/sbin --setenv HOME /home/deniz --setenv USER deniz --setenv LANG "$locale" --setenv TZ Europe/Istanbul
    --setenv XDG_RUNTIME_DIR /run/user/1000 --setenv XDG_CURRENT_DESKTOP KDE --setenv XDG_SESSION_TYPE wayland --setenv XDG_MENU_PREFIX plasma-
    --setenv KDE_FULL_SESSION true --setenv KDE_SESSION_VERSION 6 --setenv XDG_DATA_DIRS /usr/share
    --setenv XDG_CONFIG_DIRS /home/deniz/.config/kdedefaults:/usr/share/hale/xdg:/etc/xdg:/usr/share/kde-settings/kde-profile/default/xdg
    --setenv XCURSOR_PATH /usr/share/icons --setenv QT_QPA_PLATFORM wayland
    --setenv KWIN_SCREENSHOT_NO_PERMISSION_CHECKS 1 --setenv KWIN_WAYLAND_NO_PERMISSION_CHECKS 1 --setenv QT_FORCE_STDERR_LOGGING 1
    --setenv DBUS_SYSTEM_BUS_ADDRESS unix:path=/run/no-system-bus
    --setenv W "${size%x*}" --setenv H "${size#*x}" --setenv SCALE "$scale" --setenv OUTPUTS "${OUTPUTS:-1}" --setenv FAKE "$fake" --setenv FAKE_LANG "$lang" --setenv MOOD "$mood" --setenv BARE "$bare")
for link in bin sbin lib lib64; do
    if [[ -L $root/$link ]]; then sandbox+=(--symlink "$(readlink "$root/$link")" /$link); fi
done
[[ -z $home ]] || sandbox+=(--ro-bind "$home" /old-home)

bad=0
for scene in "$@"; do
    name=$(basename "$scene" .sh)
    [[ $scene == */* ]] || scene=$here/scenes/$scene.sh
    [[ -r $scene ]] || { echo "run.sh: there is no scene $scene" >&2; exit 64; }
    logs=$out/$name.log
    rm -rf "$logs"; mkdir -p "$logs"
    status=0
    timeout --kill-after=10 "${HALE_PATIENCE:-240}" bwrap "${sandbox[@]}" --ro-bind "$(realpath "$scene")" /scene.sh --bind "$logs" /logs \
        "${bus[@]}" bash /scenes/session.sh >"$logs/session.log" 2>&1 || status=$?
    grep -hE '^(ok|NOT OK|note|MISSING)' "$logs/session.log" || true
    for picture in "$logs"/*.png; do [[ -s $picture ]] && mv "$picture" "$out/$name-$(basename "$picture")"; done
    # What our own files complain about is a mistake, whether the scene noticed it or not.
    if grep -hE 'org[./]halelinux.*(Error|error|not defined|not a function|Unable to assign|not available|unavailable|Cannot|overridden|loop|Unknown name|ignored)' "$logs"/*.log | sort -u | head -20 | grep .; then
        status=1
    fi
    if [[ $status != 0 ]] || ! grep -q '^ok' "$logs/session.log" || grep -q '^NOT OK' "$logs/session.log"; then
        echo "FAILED: $name (exit $status), logs in $logs"
        tail -5 "$logs/session.log"
        bad=1
    else
        echo "passed: $name"
    fi
done
exit $bad
