#!/bin/bash
# Checks every QML file and every package description of the build.
#
# qmllint must know Plasma, so it runs inside a tree that has it. HALE_RUN is the command that enters
# such a tree and HALE_ROOT the place of this repository in there; without them the tools of this
# computer are used. Example on the build machine:
#
#	HALE_RUN="bash /content/scripts/in-root.sh /content/ram/root -b $PWD:/src -b /content/w/desktop-tools:/t" HALE_ROOT=/src make check
set -euo pipefail
cd "$(dirname "$0")/.."

for file in $(find plasmoids wallpapers layout -name metadata.json); do
    python3 -I - "$file" <<'PY'
import json, os, sys
path = sys.argv[1]
data = json.load(open(path, encoding="utf-8"))
plugin = data["KPlugin"]
folder = os.path.basename(os.path.dirname(path))
assert plugin["Id"] == folder, f"{path}: the id {plugin['Id']} is not the folder {folder}"
for key in ("Name", "Name[tr]", "Description", "Description[tr]", "Version"):
    assert plugin.get(key), f"{path}: {key} is missing"
assert data.get("KPackageStructure"), f"{path}: KPackageStructure is missing"
PY
done
echo "package descriptions: fine"

long=$(git ls-files -co --exclude-standard 2>/dev/null | grep -E '\.(qml|js|go|sh|frag|vert)$' || find . -path ./build -prune -o -type f -regextype posix-extended -regex '.*\.(qml|js|go|sh|frag|vert)' -print)
long=$(for file in $long; do lines=$(wc -l < "$file"); ((lines <= 500)) || echo "$file has $lines lines, 500 are allowed"; done)
[[ -z $long ]] || { echo "$long" >&2; exit 1; }

run=${HALE_RUN:-} root=${HALE_ROOT:-$PWD}
lint=$($run bash -c 'for p in /t/usr/lib64/qt6/bin/qmllint /usr/lib64/qt6/bin/qmllint /usr/lib/qt6/bin/qmllint; do [ -x $p ] && echo $p && break; done; true')
if [[ -z $lint ]]; then
    echo "qmllint is missing: the QML files were NOT checked" >&2
    [[ ${HALE_LINT:-} == optional ]] && exit 0
    exit 1
fi
files=$(cd build/root && find . -name '*.qml' -not -path '*/widgets/examples/*' | sort | sed "s|^\.|$root/build/root|")
imports="-I $root/build/root/lib64/qt6/qml -I /usr/lib64/qt6/qml"
# Kirigami.Theme, Plasmoid and the model roles are attached or handed over at run time; what qmllint
# cannot know about them is not a mistake. Everything else is.
$run env LD_LIBRARY_PATH=/t/usr/lib64 "$lint" $imports --max-warnings 0 \
    --unqualified warning --missing-property info --unresolved-type info --import info \
    --uncreatable-type info --context-properties warning --signal-handler-parameters info \
    --use-proper-function info --read-only-property info $files
# A widget gets the name "hale" from whoever shows it. Every other name has to be its own.
strange=$($run env LD_LIBRARY_PATH=/t/usr/lib64 "$lint" -I /usr/lib64/qt6/qml --unqualified warning --missing-property info \
    $(find build/root/share/hale/widgets/examples -name '*.qml' | sort | sed "s|^|$root/|") 2>&1 | grep -A2 '^\(Warning\|Error\)' | awk '
    /^(Warning|Error)/ { head = $0; next } /^ *\^/ { if (substr(line, index($0, "^"), 5) != "hale." || head !~ /unqualified/) print head; next } { line = $0 }' || true)
[[ -z $strange ]] || { echo "$strange" >&2; exit 1; }
echo "QML: fine"
