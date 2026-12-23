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
$run env LD_LIBRARY_PATH=/t/usr/lib64 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software LANG=tr_TR.UTF-8 TZ=Europe/Istanbul \
    "$runner" -import "$root/build/root/lib64/qt6/qml" -import /usr/lib64/qt6/qml -input "$root/tests/qml"
