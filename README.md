# Hale desktop

What a person sees and uses after logging in to Plasma 6.8: the sky, the line at the bottom of the
screen, the command field, the activity stream and the calendar.

| directory | becomes | what it is |
|---|---|---|
| `module/` | `/usr/lib64/qt6/qml/org/halelinux/desktop/` | colours, words, ring, sheet and the connection to the session, shared by all parts |
| `plasmoids/` | `/usr/share/plasma/plasmoids/` | the strip and what stands on it: clock, field, stream |
| `wallpapers/` | `/usr/share/plasma/wallpapers/` | the sky with the great halo, which shows what Memo is doing |
| `layout/` | `/usr/share/plasma/` | gives every new user and every new screen this desktop, once |
| `cmd/hale-field/` | `/usr/libexec/hale-field` | stands where Plasma expects its search window and leads to the field |
| `systemd/` | `/usr/lib/systemd/user/` | starts `hale-field` where Plasma would start its search window |
| `defaults/` | `/usr/share/hale/` | which applications the field shows first |
| `tools/` | | Go programs that write `Tokens.js` and the cloud of the sky |
| `tests/fake-session/` | | plays `org.halelinux.Session1` for pictures and tests |

Colours, sizes and the ring are defined in the brand repository; `tokens/tokens.json` is a copy, and
`make check` compares the two when the repositories lie side by side. Everything talks only to
`org.halelinux.Session1` (contract 4 in the core repository) and works without it as well. Window
frames, colour schemes, the window switcher and the shell package that names this layout are in the
theme repository.

## Keys

| | |
|---|---|
| Meta, Alt+F1, Alt+Space, Alt+F2, or typing on the empty desktop | the field |
| Meta+A | the stream |
| Meta+C | the calendar |
| Meta+Alt+P | the strip; Tab or the arrows go on, Escape leaves |

## Building

Needs Go 1.27, for the checks also Qt 6.12 and Plasma 6.8.

    make build                       # writes build/root
    make check                       # formatting, linting and tests, see tests/lint.sh
    make install DESTDIR=/some/tree  # copies files, starts nothing

The compiled shaders (`*.qsb`) are part of the repository, because the machine that builds the image
has no Qt. `tools/shaders.sh` writes them again after a change.
