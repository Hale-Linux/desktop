# Hale desktop

What a person sees and uses after logging in to Plasma 6.8: the sky, the line at the bottom of the
screen, the command field, the side panel for talking to Memo, the activity stream and the calendar.

| directory | becomes | what it is |
|---|---|---|
| `module/` | `/usr/lib64/qt6/qml/org/halelinux/desktop/` | colours, words, ring, sheet and the connection to the session, shared by all parts |
| `plasmoids/` | `/usr/share/plasma/plasmoids/` | the strip and what stands on it: clock, side panel, field, stream |
| `wallpapers/` | `/usr/share/plasma/wallpapers/` | the living sky, the wallpapers of Hale or an own picture, with the ring that shows what Memo is doing |
| `layout/` | `/usr/share/plasma/` | gives every new user and every new screen this desktop, once |
| `cmd/hale-field/` | `/usr/libexec/hale-field` | stands where Plasma expects its search window and leads to the field; `--mend` puts back lost parts of the strip |
| `cmd/hale-widgets/` | `/usr/libexec/hale/hale-widgets` | shows the widgets of a person, each in a sandbox, see below |
| `internal/` | | its parts: the filter before the window manager, the design and the state of widgets, what they can know |
| `widgets/` | `/usr/share/hale/widgets/` | the frame that draws them, the reference for assistants (`guide.json`) and examples |
| `systemd/` | `/usr/lib/systemd/user/` | starts `hale-field` where Plasma would start its search window, `--mend` once after login, and `hale-widgets` when a design has a widget |
| `defaults/` | `/usr/share/hale/` | which applications the field shows first |
| `tools/` | | Go programs that write `Tokens.js` and the cloud of the sky |
| `tests/fake-session/` | | plays `org.halelinux.Session1` for pictures and tests |
| `tests/session/` | | plays scenes in a whole Plasma without a screen, with real keys and a real pointer |

Colours, sizes and the ring are defined in the brand repository; `tokens/tokens.json` is a copy, and
`make check` compares the two when the repositories lie side by side. Everything talks only to
`org.halelinux.Session1` (contracts 4, 8 and 9 in the core repository) and works without it as well. Window
frames, colour schemes, the window switcher and the shell package that names this layout are in the
theme repository.

## Keys

| | |
|---|---|
| Meta, Alt+F1, Alt+Space, Alt+F2, or typing on the empty desktop | the field |
| Meta+M | the side panel; there Ctrl+N begins a new chat, Ctrl+Tab changes it, Escape closes |
| Meta+A | the stream |
| Meta+C | the calendar |
| Meta+Alt+P | the strip; Tab or the arrows go on, Escape leaves |

## Looks that a person changed

The property `Look` of the session holds them as JSON, in the format of the design repository. `module/Design.js`
reads it, and whatever is broken or out of its limits becomes a value that works: a strip is 40 to 96 high and at
least 0.35 opaque, text is 0.8 to 2 times its size, and words keep a contrast of 4.5 to what they stand on. The
lock screen always has the looks of Hale.

Below the input of the side panel stands whom the next chat is with: Memo, or another assistant such as Claude or
Codex. The list behind that name comes from the property `Assistants` (CONTRACTS.md of `core`, chapter 4), leads to
signing in, and makes one the main assistant that the field asks too. Memo is always in it. A chat keeps its assistant.

Everything on the strip stands on one centre line, and the sheets lie free, 8 px from the strip and from the edge. Over
the sky of Hale the strip is a faint paper with a hairline. Over a window, a picture, a plain colour or a sky of the
other time of day it gets a ground, as dense as its words need to be read; the scene `ground` measures that. The scene
`buttons` presses every button of the strip and of the sheets, with the pointer and with the keys.

The field with its ring, the side panel, the stream, the status icons and the strip can look different but not go
away: edit mode does not offer to remove them, and once after login `hale-strip.service` puts back a missing one.
A desktop that somebody arranged without the strip is left alone.

## Widgets

A person asks an assistant for a widget, and it writes one: a folder with `main.qml` and `widget.json`. `hale-design` keeps
it and lists it in `look.json`; `hale-widgets` shows it. `widgets/guide.json` says what a widget has and may do.

Nobody trusts that code. It runs outside of Plasma in bubblewrap, without the home, a network, a message bus, devices or other
programs, all widgets together in one program of Qt (`qml`) with the software renderer. Its way to the window manager
leads through two more doors in `internal/shield`: KWin holds the connection for sandboxed (security context), and a filter shows
it 11 interfaces of 67. It has no clipboard, no normal windows and no way to press keys or to record. Whatever it asks
for, it never gets the keyboard, lies below the strip, sheets and approval, and is at most 900 x 700 large; one widget, behind
the windows, may be as large as the screen, and clicks go through it unless it has something to press. Opening an
application, filling the field, moving and removing need a real press of the person, which the filter sees.

* Data comes from `internal/feed`, and only what a widget names is measured, never while the screen is locked.
* A person drags a widget, pulls its lower right corner, or presses the right button: move and resize, change, remove. The end
  of a move goes to `hale-design apply`, so it can be taken back.
* What became of each widget stands in `~/.local/state/hale/widgets.json`, with the last mistake for the assistant that repairs it.
  What widgets keep is in `~/.local/state/hale/widget-values/`.
* When the sandbox ends, or does not answer for 5 seconds, its widgets are split into two sandboxes, and again, until the one that did
  it is alone. That one is left out until its source changes, and says so in one sentence.
* Limits: 200 MB for each program, and in `hale-widgets.service` 256 MB and 60 % of a core for everything together. Without a widget
  nothing runs; `hale-widgets.path` waits for the first one.

The image needs `bubblewrap`, `layer-shell-qt`, `pactl`, `wpctl` and the program `qml` of Qt, as `/usr/libexec/hale-qml` or `/usr/bin/qml-qt6`.

## Building

Needs Go 1.27, for the checks also Qt 6.12 and Plasma 6.8.

    make build                       # writes build/root
    make check                       # formatting, linting and tests, see tests/lint.sh
    make session                     # the scenes alone; tests/session/run.sh plays others and explains itself
    make install DESTDIR=/some/tree  # copies files, starts nothing

The compiled shaders (`*.qsb`) are part of the repository, because the machine that builds the image
has no Qt. `tools/shaders.sh` writes them again after a change.

## Licence

GPL-3.0-or-later, see `LICENSE`.
