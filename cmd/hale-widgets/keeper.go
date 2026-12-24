package main

import (
	"encoding/json"
	"fmt"
	"path/filepath"
	"slices"
	"strings"
	"time"

	"github.com/Hale-Linux/desktop/internal/shield"
	"github.com/Hale-Linux/desktop/internal/widget"
)

const (
	patience  = 5 * time.Second  // for an answer of the one who draws
	beginning = 25 * time.Second // for the first one, on a slow computer
	heartbeat = 15 * time.Second // a sign of life is asked for this often when nothing else is sent
	searching = 2 * time.Second  // and this often while a culprit is looked for
	strikes   = 2                // so often a widget may stop the others
	together  = 10 * time.Minute // after this time without trouble all share one sandbox again
	click     = 10 * time.Second // how long a press of the person allows one action
)

const tooMuch = "It wanted too much memory: all widgets together have 200 MB."

// sandbox is what the keeper needs of a box.
type sandbox interface {
	tell(message any) bool
	refused() string
	stop()
}

// group is one sandbox and the widgets in it. Normally there is one. When it stops, nobody can tell from
// outside which widget did it, so its widgets are split into two, and again, until the one is alone.
type group struct {
	number int
	ids    []string
	box    sandbox
	ready  bool
	owed   time.Time       // since when an answer is missing
	told   time.Time       // when something was sent last
	sent   int             // messages so far
	why    string          // why it was ended, when that was us
	over   bool            // ended on purpose, nothing to look into
	split  bool            // one of these stopped a sandbox before
	wrong  map[string]bool // sources that made a mistake since they were loaded
}

// keeper has all state, and everything in it happens on one goroutine.
type keeper struct {
	context string // the socket that the window manager holds for sandboxed
	folder  string // for our own sockets
	store   string
	book    *widget.Book
	kept    *widget.Kept
	start   func(g *group, limits shield.Limits) (sandbox, error)
	act     func(g *group, s said)
	now     func() time.Time

	look    widget.Look
	mood    string
	groups  []*group
	count   int
	hits    map[string]int // how often a widget stopped its sandbox, by its source
	merge   time.Time
	unready int // sandboxes in a row that never drew anything
	again   time.Time
	// what was said last, for sandboxes that start later
	latest map[string]any
}

func (k *keeper) find(id string) *widget.Placed {
	for i := range k.look.Widgets {
		if k.look.Widgets[i].ID == id {
			return &k.look.Widgets[i]
		}
	}
	return nil
}

func (k *keeper) groupOf(id string) *group {
	for _, g := range k.groups {
		if slices.Contains(g.ids, id) {
			return g
		}
	}
	return nil
}

func (k *keeper) stopped(p widget.Placed) bool {
	s, ok := k.book.Of(p.ID, p.Hash)
	return ok && s.State == widget.Stopped
}

// design takes over a new look. Widgets come, go and change without a restart, except when the limits of
// their sandbox have to grow.
func (k *keeper) design(look widget.Look) {
	old := k.look
	k.look = look
	ids := map[string]bool{}
	for _, p := range look.Widgets {
		ids[p.ID] = true
	}
	if err := k.book.Keep(ids); err != nil {
		note("cannot write down the state: %v", err)
	}
	// What was changed is given another chance, wherever it was.
	for _, p := range old.Widgets {
		if now := k.find(p.ID); now == nil || now.Hash != p.Hash {
			delete(k.hits, p.ID)
		}
	}
	var homeless []string
	for _, p := range look.Widgets {
		if k.groupOf(p.ID) == nil && !k.stopped(p) {
			homeless = append(homeless, p.ID)
		}
	}
	for _, g := range slices.Clone(k.groups) {
		before := limitsOf(old, g.ids)
		g.ids = slices.DeleteFunc(g.ids, func(id string) bool { p := k.find(id); return p == nil || k.stopped(*p) })
		if g == k.groups[0] {
			g.ids = append(g.ids, homeless...)
			homeless = nil
		}
		if len(g.ids) == 0 && (len(k.groups) > 1 || len(look.Widgets) == 0) {
			k.end(g)
			continue
		}
		if limitsOf(look, g.ids) != before {
			k.end(g)
			k.begin(g.ids, g.split)
			continue
		}
		g.tell(k, k.layout(g))
		k.catchUp(g)
	}
	if len(homeless) > 0 || len(k.groups) == 0 && len(look.Widgets) > 0 {
		k.begin(homeless, false)
	}
}

func limitsOf(look widget.Look, ids []string) shield.Limits {
	l := shield.Limits{Surfaces: 2*widget.Most + 4, Width: shield.MostWidth, Height: shield.MostHeight}
	for _, p := range look.Widgets {
		if !slices.Contains(ids, p.ID) {
			continue
		}
		if p.Layer == "above" {
			l.Above = true
		} else if p.Large(shield.MostWidth, shield.MostHeight) {
			l.Width, l.Height = uint32(max(p.Width, shield.MostWidth)), uint32(max(p.Height, shield.MostHeight))
		}
	}
	return l
}

// begin opens a sandbox for these widgets.
func (k *keeper) begin(ids []string, suspects bool) {
	k.count++
	g := &group{number: k.count, ids: slices.Clone(ids), owed: k.now(), split: suspects, wrong: map[string]bool{}}
	b, err := k.start(g, limitsOf(k.look, ids))
	if err != nil {
		note("%v", err)
		k.unready++
		k.again = k.now().Add(patience)
		return
	}
	g.box = b
	k.groups = append(k.groups, g)
	g.tell(k, map[string]any{"look": k.look.Raw, "mood": k.mood})
	g.tell(k, k.layout(g))
	k.catchUp(g)
}

func (g *group) tell(k *keeper, message any) {
	if g.box == nil {
		return
	}
	if !g.box.tell(message) {
		return
	}
	g.sent++
	g.told = k.now()
	if g.ready && g.owed.IsZero() {
		g.owed = g.told
	}
}

func (k *keeper) layout(g *group) map[string]any {
	list := []widget.Placed{}
	for _, p := range k.look.Widgets {
		if slices.Contains(g.ids, p.ID) {
			p.Path = "" // where the person keeps things is nothing for a widget
			list = append(list, p)
		}
	}
	if len(k.groups) > 0 && g != k.groups[0] {
		return map[string]any{"widgets": list}
	}
	// Who is left out stays visible, as one sentence and without its code.
	for _, p := range k.look.Widgets {
		if k.stopped(p) {
			p.Path, p.Layer, p.Stopped = "", "desktop", true
			p.Width, p.Height = min(p.Width, shield.MostWidth), min(p.Height, shield.MostHeight)
			list = append(list, p)
		}
	}
	return map[string]any{"widgets": list}
}

// catchUp tells widgets what they keep and what is known already.
func (k *keeper) catchUp(g *group) {
	for _, id := range g.ids {
		p := k.find(id)
		values := map[string]any{}
		for _, name := range p.Manifest.Data {
			if v, ok := k.latest[name]; ok {
				values[name] = v
			}
		}
		g.tell(k, map[string]any{"to": id, "kept": k.kept.All(id), "data": values})
	}
}

// data goes to every widget that asked for it.
func (k *keeper) data(name string, value any) {
	k.latest[name] = value
	for _, g := range k.groups {
		for _, id := range g.ids {
			if p := k.find(id); p != nil && slices.Contains(p.Manifest.Data, name) {
				g.tell(k, map[string]any{"to": id, "data": map[string]any{name: value}})
			}
		}
	}
}

func (k *keeper) all(message map[string]any) {
	for _, g := range k.groups {
		g.tell(k, message)
	}
}

// end closes a sandbox on purpose.
func (k *keeper) end(g *group) {
	g.over = true
	k.groups = slices.DeleteFunc(k.groups, func(o *group) bool { return o == g })
	if g.box != nil {
		g.box.stop()
	}
}

func (k *keeper) hear(g *group, s said) {
	if g.over {
		return
	}
	switch s.Op {
	case "back": // it is done with s.Line messages, and gets those that wait right now
		if g.owed = (time.Time{}); s.Line < g.sent {
			g.owed = k.now()
		}
	case "ready":
		g.ready, g.owed, k.unready = true, k.now(), 0
	case "loaded", "trouble":
		k.reported(g, s)
	default:
		k.act(g, s)
	}
}

func (k *keeper) reported(g *group, s said) {
	id := s.ID
	if s.Op == "trouble" { // it only knows the source, and one source can be in use twice
		for _, p := range k.look.Widgets {
			if p.Hash == s.Name && slices.Contains(g.ids, p.ID) {
				id = p.ID
				break
			}
		}
	}
	p := k.find(id)
	if p == nil || k.stopped(*p) || !slices.Contains(g.ids, id) || s.Op == "loaded" && s.Name != p.Hash {
		return
	}
	state, trouble := widget.Running, (*widget.Trouble)(nil)
	if s.Text == "" && g.wrong[p.Hash] {
		return // the mistake came first, while it was loaded
	}
	if strings.Contains(s.Text, "out of memory") {
		// It would sit on all there is, and leave nothing for the others. Who it was shows the search.
		k.close(g, tooMuch)
		return
	}
	if s.Text != "" {
		g.wrong[p.Hash] = true
		state, trouble = widget.Failed, &widget.Trouble{Text: s.Text, File: filepath.Base(s.File), Line: max(0, s.Line)}
		if s.File == "" {
			trouble.File = ""
		}
	}
	if err := k.book.Set(id, p.Hash, state, trouble); err != nil {
		note("cannot write down the state: %v", err)
	}
}

// gone is called when a sandbox ended.
func (k *keeper) gone(g *group) {
	if g.over {
		return
	}
	k.end(g)
	if !g.ready || len(g.ids) == 0 {
		// Nothing was drawn at all: that is not the fault of a widget, but of what is around it.
		k.unready++
		k.again = k.now().Add(time.Duration(k.unready) * 2 * time.Second)
		return
	}
	why := g.why
	if g.box != nil && why == "" {
		if refused := g.box.refused(); refused != "" {
			why = "It was ended, because it did what no widget may do: " + refused + "."
		}
	}
	if why == "" {
		why = "It ended without a word. Most of the time that is too much memory: all widgets together have 200 MB."
	}
	k.merge = k.now().Add(together)
	if len(g.ids) > 1 {
		note("one of %d widgets stopped the others, looking for it", len(g.ids))
		half := len(g.ids) / 2
		k.begin(g.ids[:half], true)
		k.begin(g.ids[half:], true)
		return
	}
	id := g.ids[0]
	p := k.find(id)
	k.hits[id]++
	if k.hits[id] < strikes && !g.split {
		k.begin(g.ids, false)
		return
	}
	note("the widget %s is left out: %s", id, why)
	delete(k.hits, id)
	k.merge = k.now().Add(patience)
	if err := k.book.Set(id, p.Hash, widget.Stopped, &widget.Trouble{Text: why}); err != nil {
		note("cannot write down the state: %v", err)
	}
	if len(k.groups) == 0 {
		k.begin(nil, false)
	} else {
		k.groups[0].tell(k, k.layout(k.groups[0]))
	}
}

// close ends a sandbox because of what a widget did; gone follows from it.
func (k *keeper) close(g *group, why string) {
	if g.why == "" {
		g.why = why
		g.box.stop()
	}
}

func (g *group) pulse() time.Duration {
	if g.split {
		return searching
	}
	return heartbeat
}

// tick looks after everything that depends on time, and says when it wants to be called again.
func (k *keeper) tick() (time.Time, error) {
	now := k.now()
	next := now.Add(time.Hour)
	soon := func(t time.Time) {
		if t.Before(next) {
			next = t
		}
	}
	for _, g := range slices.Clone(k.groups) {
		limit := patience
		if !g.ready {
			limit = beginning
		}
		switch {
		case !g.owed.IsZero() && now.Sub(g.owed) >= limit:
			k.close(g, fmt.Sprintf("It did not answer for %d seconds. Most of the time that is a loop without an end.", int(limit.Seconds())))
		case !g.owed.IsZero():
			soon(g.owed.Add(limit))
		case now.Sub(g.told) >= g.pulse():
			g.tell(k, map[string]any{"beat": true})
			soon(now.Add(patience))
		default:
			soon(g.told.Add(g.pulse()))
		}
	}
	if len(k.groups) > 1 && !k.merge.IsZero() {
		if now.Before(k.merge) {
			soon(k.merge)
		} else {
			k.merge = time.Time{}
			k.rest()
		}
	}
	if !k.again.IsZero() {
		if k.unready > 4 {
			return next, fmt.Errorf("widgets cannot be shown")
		}
		if now.Before(k.again) {
			soon(k.again)
		} else {
			k.again = time.Time{}
			k.rest()
		}
	}
	return next, nil
}

// rest puts all widgets that work into one sandbox.
func (k *keeper) rest() {
	for _, g := range slices.Clone(k.groups) {
		k.end(g)
	}
	var ids []string
	for _, p := range k.look.Widgets {
		if !k.stopped(p) {
			ids = append(ids, p.ID)
		}
	}
	if len(k.look.Widgets) > 0 {
		k.begin(ids, false)
	}
}

func (k *keeper) changeMood(mood string) {
	if mood == k.mood {
		return
	}
	k.mood = mood
	k.all(map[string]any{"mood": mood})
}

func (k *keeper) changeLook(raw json.RawMessage) {
	k.all(map[string]any{"look": raw, "mood": k.mood})
}
