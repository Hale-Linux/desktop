# The words for the look lead to the page of Hale Center about it. A small stand-in for the center
# only writes down how it was called.
mkdir -p ~/.local/share/applications
cat > ~/.local/share/applications/org.halelinux.center.desktop <<EOF
[Desktop Entry]
Type=Application
Name=Hale Center
Name[tr]=Hale Merkezi
Exec=sh -c "echo whole > $HOME/called"
Icon=hale
Actions=updates;look;

[Desktop Action updates]
Name=Updates
Name[tr]=Güncellemeler
Exec=sh -c "echo updates > $HOME/called"

[Desktop Action look]
Name=Look
Name[tr]=Görünüm
Exec=sh -c "echo look > $HOME/called"
EOF
say() { [[ $FAKE_LANG == tr ]] && echo "$1" || echo "$2"; }
marked() { see tree | grep "list item | $1," | grep -q selected; }
called() { [[ $(cat ~/called 2>/dev/null) == look ]]; }
until_ 20 see is "$(say Akış Activity)" button; kbuildsycoca6 >/dev/null 2>&1; sleep 2
for word in $(say "gorunum tema varsayilan" "look theme default"); do
    rm -f ~/called
    hands press Meta wait 1200 type "$word" wait 1500
    check "$word finds the page about the look first" until_ 6 marked "$(say Görünüm Look)"
    shot "$word"
    hands press Return
    check "$word opens it" until_ 6 called
    sleep 0.8
done
