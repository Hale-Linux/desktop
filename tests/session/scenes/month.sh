# The calendar stays whole when a design makes all text twice as large, also on a small screen.
say() { [[ $FAKE_LANG == tr ]] && echo "$1" || echo "$2"; }
low() { see tree | grep "button | $(say "Tarih ve saat ayarları" "Date and time settings")" | cut -d'|' -f4 | awk -F, -v h="$H" -v s="$1" '{ found = 1; exit !($2 + $4 <= h - s) } END { if (!found) exit 1 }'; }
until_ 20 see is "$(say Akış Activity)" button; sleep 2
for size in 1 2 0.8; do
    play Look "{\"version\": 1, \"scale\": $size}"; sleep 1
    hands press Meta C wait 1200
    shot "text-$size"
    check "all of it stands above the strip with text of $size" low 56
    hands press Escape wait 800
done
