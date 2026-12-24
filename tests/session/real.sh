# The same widgets with the real hale-design: put, an error, a repair, a move by hand, undo and removal. It needs that
# program at usr/libexec/test/hale-design of a tree:
#
#	bash tests/session/run.sh -w -b TREE tests/session/real.sh
. /scenes/widgets.sh
[[ -x /usr/libexec/test/hale-design ]] || { echo "NOT OK there is no hale-design"; return; }
real() { /usr/libexec/test/hale-design "$@" 2>&1 | tee -a /logs/real.log; }
printf '#!/bin/bash\nexec /usr/libexec/test/hale-design "$@"\n' > ~/bin/hale-design
text() { printf '"'; sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' "$1" | sed -z 's/\n/\\n/g; s/\t/\\t/g'; printf '"'; }
# whole FOLDER: what an assistant sends
whole() { printf '{"files": {"main.qml": %s, "widget.json": %s}}' "$(text "$1/main.qml")" "$(text "$1/widget.json")"; }
fine() { grep -q '"ok": *true' <<< "$1"; }

said=$(whole /src/widgets/examples/clock | real widget put saat); echo "note ${said:0:300}"
check "the design takes a widget" fine "$said"
runner
check "and it runs" until_ 15 said saat running
echo '{"widgets": {"saat": {"anchor": "top-right", "x": 24, "y": 24, "width": 260, "height": 130}}}' | real apply >/dev/null; sleep 1
hands move 1700 60 down wait 100 move 1650 100 wait 100 move 900 400 wait 200 up wait 600
check "a move by hand is in the design" until_ 5 grep -q '"center"' ~/.config/hale/design.json
sleep 0.5; shot moved
real undo >/dev/null; sleep 0.7; shot undone
check "and can be taken back" grep -q '"top-right"' ~/.config/hale/design.json
whole /src/tests/widgets/broken | real widget put saat >/dev/null
check "a mistake is known" until_ 5 said saat failed
said=$(real widget show saat); echo "note $(tail -c 300 <<< "$said" | tr -d '\n')"
check "and told to whoever asks" grep -q "Expected token" <<< "$said"
whole /src/widgets/examples/clock | real widget put saat >/dev/null
check "repaired" until_ 5 said saat running
hands move 1700 60 rightclick wait 600; shot menu
hands move 1740 160 click wait 300
check "removed by hand" until_ 5 eval '! grep -q saat ~/.config/hale/look.json'
check "without widgets the program ends" until_ 12 eval '! kill -0 $widgets 2>/dev/null'
