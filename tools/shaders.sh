#!/bin/bash
# Compiles the shaders of the wallpaper. The results are kept in the repository, because the machine
# that builds the image has no Qt; run this after changing a shader. HALE_RUN and HALE_ROOT are
# explained in tests/lint.sh.
#
# usage: tools/shaders.sh [--check]     --check: only say whether the results fit the sources
set -euo pipefail
cd "$(dirname "$0")/../wallpapers/org.halelinux.wallpaper/contents/shaders"
run=${HALE_RUN:-} here=${HALE_ROOT:+$HALE_ROOT/wallpapers/org.halelinux.wallpaper/contents/shaders}
here=${here:-$PWD} suffix=
[[ ${1:-} == --check ]] && suffix=.new
qsb=$($run bash -c 'for p in /t/usr/lib64/qt6/bin/qsb /usr/lib64/qt6/bin/qsb /usr/lib/qt6/bin/qsb; do [ -x $p ] && echo $p && break; done; true')
if [[ -z $qsb ]]; then
    echo "qsb is missing: the shaders were NOT compiled" >&2
    [[ -n $suffix && ${HALE_LINT:-} == optional ]] && exit 0
    exit 1
fi
for source in *.frag *.vert; do
    $run env LD_LIBRARY_PATH=/t/usr/lib64 "$qsb" --glsl "100 es,120,150,300 es" \
        -o "$here/$source.qsb$suffix" "$here/$source"
    if [[ -n $suffix ]]; then
        # what is inside counts: each version of qsb packs the same shader into other bytes
        dump() { $run env LD_LIBRARY_PATH=/t/usr/lib64 "$qsb" -d "$here/$1"; }
        same=yes; old=$(dump "$source.qsb") new=$(dump "$source.qsb$suffix")
        [[ -n $new && $old == "$new" ]] || same=no
        rm -f "$source.qsb$suffix"
        [[ $same == yes ]] || { echo "$source was changed: run tools/shaders.sh" >&2; exit 1; }
    fi
done
echo "shaders: fine"
