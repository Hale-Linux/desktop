#!/bin/bash
# Runs the QML tests. See lint.sh for HALE_RUN and HALE_ROOT.
set -euo pipefail
cd "$(dirname "$0")/.."
run=${HALE_RUN:-} root=${HALE_ROOT:-$PWD}
runner=$($run bash -c 'for p in /t/usr/lib64/qt6/bin/qmltestrunner /usr/lib64/qt6/bin/qmltestrunner /usr/lib/qt6/bin/qmltestrunner; do [ -x $p ] && echo $p && break; done; true')
if [[ -z $runner ]]; then
    echo "qmltestrunner is missing: the QML tests were NOT run" >&2
    [[ ${HALE_LINT:-} == optional ]] && exit 0
    exit 1
fi
# Nothing in here may reach the screen, the files or the helpers of whoever runs it.
private=$(mktemp -d)
trap 'rm -rf "$private"' EXIT
quiet=(env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u XDG_CURRENT_DESKTOP XDG_RUNTIME_DIR="$private" QT_NO_XDG_DESKTOP_PORTAL=1 GIO_USE_VFS=local NO_AT_BRIDGE=1 LD_LIBRARY_PATH=/t/usr/lib64 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software LANG=tr_TR.UTF-8 TZ=Europe/Istanbul)
# the last one is searched first
modules=(-import /usr/lib64/qt6/qml -import "$root/build/root/lib64/qt6/qml")
# The report decides together with the exit status: proot, in which the build machine runs this,
# sometimes loses the status.
passed() {
    tee /dev/stderr | awk '/^Totals: [1-9][0-9]* passed, 0 failed/ { fine = 1 } /^FAIL!/ { bad = 1 } END { exit bad || !fine }'
}
$run "${quiet[@]}" "$runner" "${modules[@]}" -input "$root/tests/qml" | passed

# The connection to the session service, with a stand-in for it on a bus of its own.
if ! $run bash -c 'command -v dbus-run-session' >/dev/null; then
    echo "dbus-run-session is missing: the tests with the session service were NOT run" >&2
    [[ ${HALE_LINT:-} == optional ]] && exit 0
    exit 1
fi
$run "${quiet[@]}" dbus-run-session -- bash "$root/tests/service/run.sh" "$root/build/fake-session" \
    "$runner" "${modules[@]}" -input "$root/tests/service" | passed
