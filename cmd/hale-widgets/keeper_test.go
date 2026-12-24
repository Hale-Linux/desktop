package main

import (
	"errors"
	"fmt"
	"path/filepath"
	"slices"
	"testing"
	"time"

	"github.com/Hale-Linux/desktop/internal/shield"
	"github.com/Hale-Linux/desktop/internal/widget"
)

// play is a sandbox without a sandbox: it answers like the frame, unless a bad widget is in it.
type play struct {
	k      *keeper
	g      *group
	sent   int
	dead   bool
	limits shield.Limits
}

func (p *play) tell(any) bool   { p.sent++; return true }
func (p *play) refused() string { return "" }
func (p *play) stop() {
	p.dead = true
}

type stage struct {
	*keeper
	t       *testing.T
	clock   time.Time
	loops   map[string]bool // widgets that never answer
	crashes map[string]bool
	fail    bool // no sandbox can be opened
	mute    bool // it opens, but never draws
	all     []*play
}

func hash(id string) string {
	return fmt.Sprintf("%064x", id)
}

func look(ids ...string) widget.Look {
	l := widget.Look{Raw: []byte("{}")}
	for _, id := range ids {
		l.Widgets = append(l.Widgets, widget.Placed{ID: id, Hash: hash(id), Anchor: "center", Width: 200, Height: 100, Layer: "desktop"})
	}
	return l
}

func newStage(t *testing.T) *stage {
	folder := t.TempDir()
	s := &stage{t: t, clock: time.Unix(1000, 0), loops: map[string]bool{}, crashes: map[string]bool{}}
	s.keeper = &keeper{book: widget.OpenBook(filepath.Join(folder, "widgets.json")), kept: &widget.Kept{Folder: folder}, hits: map[string]int{}, latest: map[string]any{},
		now: func() time.Time { return s.clock }, act: func(*group, said) {}}
	s.start = func(g *group, limits shield.Limits) (sandbox, error) {
		if s.fail {
			return nil, errors.New("no")
		}
		p := &play{k: s.keeper, g: g, limits: limits}
		s.all = append(s.all, p)
		return p, nil
	}
	return s
}

func (s *stage) alive() (out [][]string) {
	for _, g := range s.groups {
		out = append(out, g.ids)
	}
	return
}

func (s *stage) has(p *play, what map[string]bool) bool {
	return slices.ContainsFunc(p.g.ids, func(id string) bool { return what[id] })
}

// run lets time pass, a second at a time.
func (s *stage) run(seconds int) error {
	for range seconds {
		for _, p := range slices.Clone(s.all) {
			switch {
			case p.dead:
				s.all = slices.DeleteFunc(s.all, func(o *play) bool { return o == p })
				s.gone(p.g)
			case s.mute:
			case !p.g.ready:
				s.hear(p.g, said{Op: "ready"})
			case s.has(p, s.crashes):
				p.dead = true
			case !s.has(p, s.loops):
				s.hear(p.g, said{Op: "back", Line: p.sent})
			}
		}
		if _, err := s.tick(); err != nil {
			return err
		}
		s.clock = s.clock.Add(time.Second)
	}
	return nil
}

func TestOneSandboxForAll(t *testing.T) {
	s := newStage(t)
	s.design(look("a", "b", "c"))
	if err := s.run(600); err != nil {
		t.Fatal(err)
	}
	if got := s.alive(); len(got) != 1 || len(got[0]) != 3 {
		t.Fatalf("sandboxes: %v", got)
	}
	first := s.all[0]
	s.design(look("a", "c", "d"))
	if got := s.alive(); len(got) != 1 || !slices.Equal(got[0], []string{"a", "c", "d"}) || first.dead {
		t.Errorf("after a change: %v, restarted %v", got, first.dead)
	}
	s.design(look())
	s.run(3)
	if len(s.all) != 0 || len(s.groups) != 0 {
		t.Error("without widgets something still runs")
	}
}

func TestTheCulpritIsFound(t *testing.T) {
	for _, way := range []string{"loop", "crash"} {
		s := newStage(t)
		ids := []string{"a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l"}
		s.design(look(ids...))
		s.run(5)
		bad := s.loops
		if way == "crash" {
			bad = s.crashes
		}
		bad["g"] = true
		s.data("cpu", 1)
		seconds := 0
		for ; seconds < 200; seconds++ {
			if st, _ := s.book.Of("g", hash("g")); st.State == widget.Stopped {
				break
			}
			if err := s.run(1); err != nil {
				t.Fatal(err)
			}
		}
		t.Logf("%s: one of twelve found after %d s", way, seconds)
		if seconds > 60 {
			t.Errorf("%s: it took %d s", way, seconds)
		}
		for _, id := range ids {
			if st, ok := s.book.Of(id, hash(id)); id != "g" && ok && st.State == widget.Stopped {
				t.Errorf("%s: %s was blamed", way, id)
			}
		}
		s.run(30)
		if got := s.alive(); len(got) != 1 || len(got[0]) != 11 {
			t.Errorf("%s: the others are not together again: %v", way, got)
		}
		repaired := look(ids...)
		repaired.Widgets[6].Hash = hash("other")
		delete(bad, "g")
		s.design(repaired)
		if got := s.alive(); len(got) != 1 || !slices.Contains(got[0], "g") {
			t.Errorf("%s: a repaired widget stays out: %v", way, got)
		}
	}
}

func TestASingleOneIsTriedTwice(t *testing.T) {
	s := newStage(t)
	s.design(look("a"))
	s.run(2)
	s.crashes["a"] = true
	s.run(1)
	delete(s.crashes, "a")
	s.run(10)
	if st, _ := s.book.Of("a", hash("a")); st.State == widget.Stopped {
		t.Fatal("one accident was enough")
	}
	s.crashes["a"] = true
	s.run(10)
	if st, _ := s.book.Of("a", hash("a")); st.State != widget.Stopped {
		t.Fatal("two were not")
	}
	if got := s.alive(); len(got) != 1 || len(got[0]) != 0 {
		t.Errorf("the sentence about it needs a sandbox without its code: %v", got)
	}
	shown := s.layout(s.groups[0])["widgets"].([]widget.Placed)
	if len(shown) != 1 || !shown[0].Stopped {
		t.Errorf("shown: %+v", shown)
	}
}

func TestWhatIsNotTheirFault(t *testing.T) {
	for _, way := range []string{"no sandbox", "nothing drawn"} {
		s := newStage(t)
		s.fail, s.mute = way == "no sandbox", way != "no sandbox"
		s.design(look("a", "b"))
		if err := s.run(400); err == nil {
			t.Errorf("%s: it never gave up", way)
		}
		if _, ok := s.book.Of("a", hash("a")); ok {
			t.Errorf("%s: a widget was blamed", way)
		}
	}
}

func TestReports(t *testing.T) {
	s := newStage(t)
	s.design(look("a", "b"))
	s.run(2)
	g := s.groups[0]
	state := func(id string) string { st, _ := s.book.Of(id, hash(id)); return st.State }
	s.hear(g, said{Op: "trouble", Name: hash("a"), File: "../../main.qml", Line: 4, Text: "TypeError"})
	s.hear(g, said{Op: "loaded", ID: "a", Name: hash("a")})
	if st, _ := s.book.Of("a", hash("a")); st.State != widget.Failed || st.Error.Line != 4 || st.Error.File != "main.qml" {
		t.Errorf("a mistake while loading: %+v", st)
	}
	s.hear(g, said{Op: "loaded", ID: "b", Name: hash("a")})
	if state("b") != "" {
		t.Error("a message about an old source was believed")
	}
	s.hear(g, said{Op: "loaded", ID: "b", Name: hash("b")})
	s.hear(g, said{Op: "loaded", ID: "nobody", Name: hash("b")})
	if state("b") != widget.Running {
		t.Error("b runs")
	}
}

func TestLimitsFollowTheDesign(t *testing.T) {
	s := newStage(t)
	l := look("a", "b")
	s.design(l)
	if got := s.all[0].limits; got.Above || got.Width != 900 || got.Height != 700 {
		t.Errorf("small ones: %+v", got)
	}
	l = look("a", "b")
	l.Widgets[1].Layer = "above"
	l.Widgets[0].Width = 2560
	s.design(l)
	s.run(2)
	if got := s.all[len(s.all)-1].limits; !got.Above || got.Width != 2560 || got.Height != 700 || len(s.groups) != 1 {
		t.Errorf("a large one and one above: %+v", got)
	}
}
