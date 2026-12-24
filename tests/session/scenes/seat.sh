# A sheet stays in its place when the design changes while it is open, with the strip at either edge. The window
# of a sheet can get a frame of some pixels around the same paper then; a paper that slips by them is a mistake.
say() { [[ $FAKE_LANG == tr ]] && echo "$1" || echo "$2"; }
# x y width height of the one window that is neither the desktop nor the strip
sheet() { windows true | grep plasmashell | cut -d'|' -f4 | awk -v w="$W" '$3 != w' | tail -1; }
sheets() { windows true | grep plasmashell | cut -d'|' -f4 | awk -v w="$W" '$3 != w' | wc -l; }
gone() { [[ $(sheets) == 0 ]]; }
same() { # BEFORE AFTER: the paper inside is where it was
    set -- $1 $2; [[ $# == 8 ]] || return 1
    local frame=$((($7 - $3) / 2)); (($5 == $1 - frame && $6 == $2 - frame && $8 == $4 + 2 * frame))
}
# Another height of the strip and wider letters give the windows another size, which is when KWin moves them.
design() { play Look '{"version":1,"look":"'"$MOOD"'","strip":{"position":"'"$1"'","height":'"${2:-56}"'}'"${3:-}"'}'; }
OTHER=',"fonts":{"text":"JetBrains Mono"},"colors":{"night":{"ground":"#16202E","text":"#E4ECF7","accent":"#7FB2FF"},"day":{"ground":"#EDF3FB","text":"#1F2A3A","accent":"#2B62B8"}}'
FLOW=$(say Akış Activity)
until_ 25 see is "$FLOW" button; sleep 3
change() { # NAME PLACE: with the sheet open, there and back
    sleep 2.5; local before after; before=$(sheet); check "$1 is open, strip at the $2" test -n "$before"
    design "$2" 40 "$OTHER"; sleep 3.5; design "$2"; sleep 3.5; after=$(sheet)
    check "$1 keeps its place when the design changes, strip at the $2" same "$before" "$after"
    same "$before" "$after" || echo "note $before became $after"
    hands press Escape wait 600; gone || { hands press Escape wait 600; }
    check "and closes" until_ 3 gone
}
for place in bottom top; do
    script "panels()[0].location = '$place'" >/dev/null; design $place; sleep 2
    hands press Meta M; change "the panel" $place
    hands press Meta; change "the menu" $place
    hands move $(see at "$(say "Saat ve takvim" "Clock and calendar")*" button) wait 80 click; change "the calendar" $place
    hands move $(see at "$FLOW" button) wait 80 click; change "the stream" $place
done
