# Whatever lies behind the strip, its words can be read: pictures, plain colours, a sky of the other
# time of day, with a ground that is whole and with one that is as thin as a design may have it.
say() { [[ $FAKE_LANG == tr ]] && echo "$1" || echo "$2"; }
paper() { # KEY VALUE...
    local lines=
    while (($#)); do lines+="d.writeConfig('$1', '$2');"; shift 2; done
    script "const d = desktops()[0]; d.wallpaperPlugin = 'org.halelinux.wallpaper'; d.currentConfigGroup = ['Wallpaper', 'org.halelinux.wallpaper', 'General']; $lines d.reloadConfig()" >/dev/null
}
place() { see tree | grep -m1 -E "^ *button \| $1 \|" | cut -d'|' -f4 | tr -d ' ' | tr , ' '; }
# From the ink to the point of the ground that is farthest from it, less how much the ground differs in
# itself just above the word: what is left is the contrast to the point that is nearest.
readable() { # PICTURE X Y WIDTH HEIGHT
    local all calm; all=$(see contrast "/logs/$1.png" "${@:2}"); calm=$(see contrast "/logs/$1.png" "$2" $(($3 + 6)) "$4" 8)
    echo "note $1: $all, the ground in itself $calm"
    # the words are thin, so their points are a little paler than their ink
    awk -v all="${all:-0}" -v calm="${calm:-99}" 'BEGIN { exit !(all / calm >= 3.9) }'
}
draw() { echo "<svg xmlns='http://www.w3.org/2000/svg' width='1920' height='1080'><rect width='1920' height='1080' fill='$2'/>${3:-}</svg>" > ~/"$1.svg"; }
draw light "#F4EFE6"; draw dark "#0B1016"
draw busy "#FFFFFF" "$(for x in {0..47}; do echo "<rect x='$((x * 40))' width='20' height='1080' fill='#000000'/>"; done)"

until_ 20 see is "$(say Akış Activity)" button; sleep 2
read -r x y w h <<< "$(place "$(say Akış Activity)")"
[[ -n ${h:-} ]] || echo "NOT OK the word for the stream has no place"
echo "note the word stands at $x $y, $w x $h"
other=day; [[ $MOOD == day ]] && other=night
for thin in 1 0.35; do
    play Look "{\"version\": 1, \"strip\": {\"opacity\": $thin}}"
    for name in light dark busy; do
        paper Kind picture Picture "$HOME/$name.svg"; sleep 2; shot "$name-$thin"
        check "readable on $name, ground $thin" readable "$name-$thin" "$x" "$y" "$w" "$h"
    done
    for name in F2F2F0 101010 7F7F7F; do
        paper Kind color Color "#$name"; sleep 1.5; shot "$name-$thin"
        check "readable on #$name, ground $thin" readable "$name-$thin" "$x" "$y" "$w" "$h"
    done
    paper Kind sky Mood $other; sleep 1.5; shot "$other-$thin"
    check "readable on the sky of the other time of day, ground $thin" readable "$other-$thin" "$x" "$y" "$w" "$h"
    paper Kind sky Mood auto; sleep 1.5; shot "sky-$thin"
    check "readable on the sky, ground $thin" readable "sky-$thin" "$x" "$y" "$w" "$h"
done
