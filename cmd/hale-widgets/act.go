package main

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"os/exec"
	"regexp"
	"strings"
	"time"
	"unicode"

	"github.com/godbus/dbus/v5"
)

var application = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9._@+-]{0,199}\.desktop$`)

const (
	designer = "hale-design"
	mostAsk  = 500 // characters
)

// hands does for a widget what it cannot do itself. Everything that reaches outside needs a real press of
// the person on one of the widgets, which the filter sees and no widget can invent.
type hands struct {
	keep   func(id, name string, value json.RawMessage) error
	run    func(stdin []byte, program string, args ...string) error
	ask    func(text string) error
	failed func() // the design did not take a change, so the widgets go back to where they were
	wrote  map[string][]time.Time
}

func newHands(k *keeper, bus *dbus.Conn, failed func()) *hands {
	return &hands{keep: k.kept.Put, run: run, failed: failed, wrote: map[string][]time.Time{},
		ask: func(text string) error {
			// The door of Hale's field: it writes the text there, and the person sends it or does not.
			ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
			defer cancel()
			return bus.Object("org.kde.krunner", "/org/kde/krunner").CallWithContext(ctx, "org.freedesktop.Application.ActivateAction", 0,
				"Query", []dbus.Variant{dbus.MakeVariant(text)}, map[string]dbus.Variant{}).Err
		}}
}

func (h *hands) act(g *group, s said, pressed func(time.Duration) bool) {
	mine := false
	for _, id := range g.ids {
		mine = mine || id == s.ID
	}
	if !mine {
		return
	}
	if s.Op == "keep" {
		if h.often(s.ID) {
			note("%s keeps values too often", s.ID)
			return
		}
		if err := h.keep(s.ID, s.Name, s.Value); err != nil {
			note("%s: %v", s.ID, err)
		}
		return
	}
	do, ok := h.wish(s)
	if !ok {
		note("%s asked for something unknown", s.ID)
		return
	}
	if !pressed(click) {
		note("%s wanted to do %q, but nobody pressed anything", s.ID, s.Op)
		return
	}
	go func() {
		if err := do(); err != nil {
			note("%s: %s: %v", s.ID, s.Op, err)
			if s.Op == "place" || s.Op == "remove" {
				h.failed()
			}
		}
	}()
}

// often allows sixty values a minute.
func (h *hands) often(id string) bool {
	now, fresh := time.Now(), h.wrote[id][:0]
	for _, t := range h.wrote[id] {
		if now.Sub(t) < time.Minute {
			fresh = append(fresh, t)
		}
	}
	if len(fresh) >= 60 {
		h.wrote[id] = fresh
		return true
	}
	h.wrote[id] = append(fresh, now)
	return false
}

// place is what a move changes, all of it numbers and one word.
type place struct {
	Anchor string `json:"anchor"`
	X      int    `json:"x"`
	Y      int    `json:"y"`
	Width  int    `json:"width"`
	Height int    `json:"height"`
}

func (h *hands) wish(s said) (func() error, bool) {
	switch s.Op {
	case "open":
		if !application.MatchString(s.Name) {
			return nil, false
		}
		return func() error { return h.run(nil, "kstart", "--application", s.Name) }, true
	case "ask":
		text := sentence(s.Text)
		return func() error { return h.ask(text) }, text != ""
	case "place":
		p := place{}
		if json.Unmarshal(s.Place, &p) != nil {
			return nil, false
		}
		return h.design(s.ID, p), true
	case "remove":
		return h.design(s.ID, nil), true
	}
	return nil, false
}

func (h *hands) design(id string, value any) func() error {
	change, err := json.Marshal(map[string]any{"widgets": map[string]any{id: value}})
	return func() error {
		if err != nil {
			return err
		}
		return h.run(change, designer, "apply")
	}
}

func run(stdin []byte, program string, args ...string) error {
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()
	command := exec.CommandContext(ctx, program, args...)
	command.Stdin = bytes.NewReader(stdin)
	out, err := command.CombinedOutput()
	if err != nil {
		return fmt.Errorf("%w: %.300s", err, out)
	}
	return nil
}

// sentence keeps one line of text that somebody can read before sending it.
func sentence(text string) string {
	text = strings.Map(func(r rune) rune {
		if unicode.IsSpace(r) {
			return ' '
		}
		if !unicode.IsPrint(r) {
			return -1
		}
		return r
	}, strings.ToValidUTF8(text, ""))
	if runes := []rune(text); len(runes) > mostAsk {
		text = string(runes[:mostAsk])
	}
	return strings.TrimLeft(text, " ")
}
