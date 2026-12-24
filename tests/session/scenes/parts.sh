# A layout that lost what everybody needs gets it back at login, and nothing else is touched.
have() { script "print(panels().filter(p => p.type === 'org.halelinux.strip').map(p => p.widgets().map(w => w.type).sort().join()).join('/'))" | tr -d "()',\n" ; }
count() { script "print(panels().reduce((n, p) => n + p.widgets('$1').length, 0))" | tr -dc 0-9; }
drop() { script "for (const p of panels()) for (const w of p.widgets('$1')) w.remove()" >/dev/null; sleep 1; }
key() { script "for (const p of panels()) for (const w of p.widgets('$1')) print('key ' + w.globalShortcut)"; }
strip() { script "const p = panels()[0]; print(['strip', p.location, Math.round(p.height), panels().length].join(' '))"; }
corner() { script "for (const p of panels()) for (const w of p.widgets('org.kde.plasma.systemtray')) { w.currentConfigGroup = ['General']; print('hides ' + w.readConfig('hiddenItems')); }"; }
mend() { /usr/libexec/hale-field --mend; }
NEEDED="org.halelinux.panel org.halelinux.field org.kde.plasma.systemtray org.halelinux.flow"

until_ 20 see is "Memo’yla konuş" button || sleep 3
check "a new layout is whole" grep -q whole <(mend)
hidden=$(corner)
check "the corner keeps some things behind the arrow" grep -q "hides org" <<< "$hidden"
script "panels()[0].addWidget('org.kde.plasma.digitalclock')" >/dev/null; sleep 1
for part in $NEEDED; do
    drop $part
    check "$part is gone" test "$(count $part)" = 0
    check "it is mended" grep -q mended <(mend)
    sleep 1
    check "$part is back once" test "$(count $part)" = 1
done
check "what the person added is still there" test "$(count org.kde.plasma.digitalclock)" = 1
check "the corner hides what it hid" test "$(corner)" = "$hidden"
check "the panel has its key again" grep -q "Meta+M" <(key org.halelinux.panel)
script "for (const w of panels()[0].widgets('org.halelinux.panel')) w.globalShortcut = 'Meta+J'" >/dev/null
check "another key is left alone" grep -q whole <(mend)
check "and stays" grep -q "Meta+J" <(key org.halelinux.panel)
script "panels()[0].location = 'left'; panels()[0].height = 20" >/dev/null; sleep 1
mend; sleep 1
check "a strip at the side or too thin comes back" grep -Eq "strip bottom (4[0-9]|[5-9][0-9]) 1" <(strip)
for part in $NEEDED; do drop $part; done
mend; sleep 2; shot mended
hands press Meta wait 1000
check "the field works after that" see is "$([[ $FAKE_LANG == tr ]] && echo "Bütün uygulamalar" || echo "All apps")" button
hands press Escape wait 700
script "for (const p of panels()) p.remove()" >/dev/null; sleep 2
check "the strip is gone" test -z "$(have)"
mend; sleep 3; shot whole
check "a lost strip comes back" test "$(count org.halelinux.field)" = 1
rm -f ~/.local/state/hale/strip
script "for (const p of panels()) p.remove(); const p = new Panel('org.kde.panel'); p.addWidget('org.kde.plasma.kickoff')" >/dev/null; sleep 2
check "a desktop of one's own is left alone" grep -q other <(mend)
check "without our strip" test "$(count org.halelinux.field)" = 0
