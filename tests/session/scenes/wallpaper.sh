# What the desktop shows is chosen in its own settings, with pictures to choose from. Needs the
# wallpapers of the brand repository: -b, or a system that has them.
if [[ ! -d /usr/share/wallpapers/HaleSea ]]; then
    echo "note the wallpapers of Hale are not here, so choosing one was NOT tried"; echo "ok nothing to choose"; return 0
fi
say() { [[ $FAKE_LANG == tr ]] && echo "$1" || echo "$2"; }
kept() { script "const d = desktops()[0]; d.currentConfigGroup = ['Wallpaper', 'org.halelinux.wallpaper', 'General']; print('$1 ' + d.readConfig('$1') + ' end')" | grep -q "$1 $2/\? end"; }

# the menu opens at the pointer; its entry for the desktop is the last but one
until_ 20 see is "$(say Akış Activity)" button; sleep 2
hands move 300 300 rightclick wait 1200 move 420 564 click wait 1500
until_ 10 see is "$(say "Canlı gökyüzü" "Living sky")" "radio button"; sleep 1
shot dialog
check "the living sky is chosen at first" see is "$(say "Canlı gökyüzü" "Living sky")" "radio button"
hands move $(inside "$(say Ufuk Horizon)" "radio button") click wait 1000
shot chosen
hands move $(inside "$(say Tamam OK)" button) click wait 1500
check "a picture of Hale is kept" until_ 15 kept Picture /usr/share/wallpapers/HaleSea
check "as a picture of the plugin of Hale" kept Kind picture
play Scene working; sleep 1.5; shot working
play Scene idle
