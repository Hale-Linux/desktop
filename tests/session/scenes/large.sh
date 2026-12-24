# One widget may be as large as the screen, behind the windows. Clicks go through it, unless it has something to press.
. /scenes/widgets.sh
put dugme tests/widgets/button center 0 0 200 100
write
runner
until_ 15 said dugme running
sleep 0.5
hands move 960 512 click wait 300
check "the button works" until_ 5 kept dugme '"pressed":1'
put buyuk tests/widgets/large top-left 0 0 1920 1024 desktop '{"opacity": 0}'
write
check "a large one runs" until_ 10 said buyuk running
sleep 1; shot screen
hands move 960 512 click wait 300
check "clicks go through it" until_ 5 kept dugme '"pressed":2'
hands move 300 300 down wait 100 move 500 500 wait 100 up wait 300
check "and it cannot be dragged by accident" test ! -s /logs/design.log
pid=$(drawing | tail -1)
echo "note drawing takes $(awk '/^Pss:/{p=$2}/^Private/{u+=$2}END{printf "%d MB, %d MB of its own", p/1024, u/1024}' /proc/$pid/smaps_rollup), the part outside $(awk '/^Pss:/{p=$2}END{printf "%d MB", p/1024}' /proc/$widgets/smaps_rollup), the helper inside $(awk '/^Pss:/{p=$2}END{printf "%d MB", p/1024}' /proc/$(pgrep -f '^/helper inside')/smaps_rollup)"
kill $widgets; wait $widgets
