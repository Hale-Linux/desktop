# Widgets that mean harm, or are only badly written. Each stands beside an honest one that has to go on.
. /scenes/widgets.sh
put saat widgets/examples/clock top-right 24 24 260 130
put uzan tests/widgets/reach bottom-left 0 0 200 100
put pencere tests/widgets/window bottom-left 220 0 200 100
put bas tests/widgets/press bottom-left 440 0 200 100
write
runner
until_ 15 said saat running
sleep 4; shot window
echo "note what it reached: $(tr -d '\n' < "$state/widget-values/uzan.json") $(tr -d '\n' < "$state/widget-values/pencere.json")"
check "no network" eval 'kept uzan "\"web\":\"0:0\""'
check "nothing of this computer" eval 'kept uzan "\"router\":\"0:0\""'
check "no home" eval '! kept uzan "\"home\":\"200" && ! kept uzan "\"home\":\"0:7"'
check "no clipboard" kept uzan '"clipboard":"false:0"'
check "not the whole screen and no keyboard" kept pencere '"got":{"width":900,"height":700,"keyboard":false}'
check "it tried without a press" kept bas '"tried":true'
check "and nothing happened" test "$(grep -c 'nobody pressed' /logs/widgets.log)" = 4 -a ! -s /logs/design.log

# the way to the window manager itself, as a program inside would have it
socket=$(ls -d "$XDG_RUNTIME_DIR"/hale-widgets/group-* | head -1)
offers "$XDG_RUNTIME_DIR/test-0" | sort > /logs/all.txt; offers "$socket" | sort > /logs/inside.txt
echo "note $(wc -l < /logs/all.txt) interfaces outside, inside: $(tr '\n' ' ' < /logs/inside.txt)"
check "neither clipboard nor recording nor windows of others" eval '! grep -qE "data_device|data_control|screencast|window_management|fake_input|xdg_wm_base|virtual_keyboard|input_method" /logs/inside.txt'
check "no faked keys" eval '! WAYLAND_DISPLAY=$socket hands move 5 5 click 2>/dev/null'
inside=$(drawing | head -1)
check "no home, no other programs, no rights" eval '[[ ! -e /proc/$inside/root/home ]] && grep -q "^CapEff:.0000000000000000" /proc/$inside/status && grep -q "^NoNewPrivs:.1" /proc/$inside/status'
check "no network card" test "$(grep -c : /proc/$inside/net/dev)" = 1
check "no message bus" eval '! grep -qE "bus" <(tr "\0" "\n" < /proc/$inside/environ)'

# who stops all others is found, alone
drop uzan; drop pencere; drop bas
put yuk widgets/examples/load top-right 24 170 280 150
put isler widgets/examples/tasks bottom-left 40 40 280 220
put dongu tests/widgets/loop center 0 0 200 100
write; began=$SECONDS
check "an endless loop is found" until_ 60 said dongu stopped; echo "note after $((SECONDS - began)) s"
sleep 1; shot loop
check "the reason is told" said dongu "loop without an end"
# They are drawn by a program that is started again, so they may be away for a moment, but only for that.
honest() { said saat running && said yuk running && said isler running; }
back() { local from; from=$(date +%s%3N); check "$1" until_ 5 honest; echo "note back after $(($(date +%s%3N) - from)) ms"; }
back "the others run"
check "one program again" until_ 20 eval '[[ $(drawing | wc -w) = 1 ]]'
drop dongu; put bellek tests/widgets/memory center 0 0 200 100; write; began=$SECONDS
check "somebody who wants all memory is found" until_ 60 said bellek stopped; echo "note after $((SECONDS - began)) s"
check "and why" said bellek "too much memory"
drop bellek; put cok tests/widgets/many center 0 0 200 100; write; began=$SECONDS
check "a flood of windows is found" until_ 60 said cok stopped; check "and why" said cok "more than 28 surfaces"; echo "note after $((SECONDS - began)) s"
check "a repaired one gets another chance" eval 'put cok widgets/examples/clock center 0 0 200 100; write; until_ 10 said cok running'
back "the honest ones run again"
sleep 4; check "and stay" honest
kill $widgets; wait $widgets
