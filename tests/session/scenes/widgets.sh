# Widgets of a person: they come, go, change, are moved, and take each other nothing.
. /scenes/widgets.sh
put saat widgets/examples/clock top-right 24 24 260 130
put yuk widgets/examples/load top-right 24 170 280 150
put isler widgets/examples/tasks bottom-left 40 40 280 220
write
began=$(date +%s%N)
runner
until_ 15 said isler running; echo "note first widgets after $((($(date +%s%N) - began) / 1000000)) ms"
check "three widgets run" eval 'said saat running && said yuk running && said isler running'
sleep 3; shot three
one=$(drawing)
check "one program draws them all" test "$(wc -w <<< "$one")" = 1

put saniye tests/widgets/seconds center 0 0 100 60; write
check "a clock with seconds ticks" until_ 8 kept saniye '"ticks":4'
drop saniye; write

# one more, while the others go on
began=$(date +%s%N)
put yeni tests/widgets/broken center 0 0 300 120; write
until_ 10 said yeni failed; echo "note a mistake is known after $((($(date +%s%N) - began) / 1000000)) ms"
check "the mistake has its place" said yeni '"line": 4'
put sonra tests/widgets/later center 0 200 300 120; write
check "a mistake that comes later is found" until_ 10 said sonra temperature
shot broken
drop yeni; drop sonra; write
check "who is gone is forgotten" until_ 5 eval '! said yeni failed'
check "the program is still the same" test "$(drawing)" = "$one"

# moving: the clock is at 1636,24, its middle at 1766,89
hands move 1700 60 down wait 100 move 1650 100 wait 100 move 900 400 wait 200 up wait 300
check "a drag writes one new place" until_ 5 grep -q '"saat":{"anchor":"center"' /logs/design.log
check "and only one" test "$(grep -c saat /logs/design.log)" = 1
shot moved
# a widget with something to press is not dragged, but pressed. Its first line is 16 + 10 + a heading below its upper edge.
hands move 120 822 click wait 500
check "a press reaches the widget" until_ 5 kept isler '"done":true'
hands move 200 800 down wait 100 move 500 500 wait 100 up wait 300
check "and moves nothing" eval '! grep -q isler /logs/design.log'
hands move 200 900 rightclick wait 700; shot menu
kill $widgets; wait $widgets; check "it ends when it is told" test $? = 0
check "and leaves nothing behind" eval '[[ -z $(drawing) ]] && [[ ! -e $XDG_RUNTIME_DIR/hale-widgets ]]'
