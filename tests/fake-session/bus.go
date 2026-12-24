package main

import (
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/godbus/dbus/v5"
	"github.com/godbus/dbus/v5/introspect"
	"github.com/godbus/dbus/v5/prop"
)

const (
	busName = "org.halelinux.Session1"
	path    = dbus.ObjectPath("/org/halelinux/Session1")
)

// service is what other programs can call.
type service struct {
	stage *stage
	conn  *dbus.Conn
	props *prop.Properties
}

func serve(s *stage) (*dbus.Conn, error) {
	conn, err := dbus.ConnectSessionBus()
	if err != nil {
		return nil, fmt.Errorf("no session bus: %w", err)
	}
	v := &service{stage: s, conn: conn}
	v.props, err = prop.Export(conn, path, prop.Map{busName: v.properties()})
	if err != nil {
		return nil, err
	}
	if err := conn.Export(v, path, busName); err != nil {
		return nil, err
	}
	if err := conn.Export(control{v}, path, "org.halelinux.Fake1"); err != nil {
		return nil, err
	}
	node := &introspect.Node{Name: string(path), Interfaces: []introspect.Interface{
		introspect.IntrospectData, prop.IntrospectData,
		{Name: busName, Methods: introspect.Methods(v), Properties: v.props.Introspection(busName), Signals: []introspect.Signal{
			{Name: "Answer", Args: []introspect.Arg{{Name: "id", Type: "s"}, {Name: "kind", Type: "s"}, {Name: "text", Type: "s"}}},
			{Name: "FlowChanged"},
		}},
		{Name: "org.halelinux.Fake1", Methods: introspect.Methods(control{v})},
	}}
	if err := conn.Export(introspect.NewIntrospectable(node), path, "org.freedesktop.DBus.Introspectable"); err != nil {
		return nil, err
	}
	reply, err := conn.RequestName(busName, dbus.NameFlagDoNotQueue)
	if err != nil {
		return nil, err
	}
	if reply != dbus.RequestNameReplyPrimaryOwner {
		return nil, errors.New(busName + " is already there")
	}
	return conn, nil
}

func (v *service) properties() map[string]*prop.Prop {
	s := v.stage
	s.mu.Lock()
	defer s.mu.Unlock()
	values := map[string]any{
		"State": s.state, "Word": s.word.in(s.lang), "Detail": s.detail.in(s.lang),
		"Step": s.step, "Steps": s.steps, "Since": s.since,
		"Ready": s.ready, "Configured": s.configured, "Pending": s.pending, "Mood": s.mood, "MoodChoice": s.moodChoice,
	}
	// tell announces the changes itself: the library would send a signal for each of them.
	out := make(map[string]*prop.Prop, len(values))
	for name, value := range values {
		out[name] = &prop.Prop{Value: value, Emit: prop.EmitFalse}
	}
	return out
}

// tell sends the properties that differ from what was sent last, all in one signal.
func (v *service) tell() {
	changed := map[string]dbus.Variant{}
	for name, p := range v.properties() {
		if old, err := v.props.Get(busName, name); err != nil || old.Value() != p.Value {
			v.props.SetMust(busName, name, p.Value)
			changed[name] = dbus.MakeVariant(p.Value)
		}
	}
	if len(changed) > 0 {
		_ = v.conn.Emit(path, "org.freedesktop.DBus.Properties.PropertiesChanged", busName, changed, []string{})
	}
}

func (v *service) say(id, kind, text string) {
	_ = v.conn.Emit(path, busName+".Answer", id, kind, text)
}

func (v *service) flowChanged() {
	_ = v.conn.Emit(path, busName+".FlowChanged")
}

// refused makes one of the errors of the contract: Unknown, Invalid, Busy, NotReady or Failed.
func refused(name string, err error) *dbus.Error {
	return dbus.NewError(busName+".Error."+name, []any{err.Error()})
}

func (v *service) Current() (string, *dbus.Error) { return v.stage.currentJSON(), nil }

func (v *service) Flow(limit int32, before int64) (string, *dbus.Error) {
	if limit < 1 || limit > 500 {
		return "", refused("Invalid", errors.New("the limit is between 1 and 500"))
	}
	return v.stage.flow(limit, before), nil
}

func (v *service) Ask(text string) (string, *dbus.Error) {
	text = strings.TrimSpace(text)
	if text == "" {
		return "", refused("Invalid", errors.New("nothing was asked"))
	}
	s := v.stage
	s.mu.Lock()
	if !s.configured || s.state == "off" {
		s.mu.Unlock()
		return "", refused("NotReady", errors.New("the assistant cannot be asked"))
	}
	if s.state == "working" || s.state == "waiting" {
		s.mu.Unlock()
		return "", refused("Busy", errors.New("something is going on already"))
	}
	s.turn++
	turn, id := s.turn, fmt.Sprintf("R%d", 100+s.turn)
	s.state, s.word, s.detail, s.since = "working", both{"Düşünüyor", "Thinking"}, both{}, time.Now().UnixMilli()
	s.current = &request{ID: id, Ask: text, State: "working"}
	s.mu.Unlock()
	v.tell()
	go v.answer(id, turn)
	return id, nil
}

// answer plays a short piece of work: two steps, then a text that arrives word by word.
func (v *service) answer(id string, turn int) {
	s := v.stage
	next := func(wait time.Duration, change func()) bool {
		time.Sleep(wait)
		s.mu.Lock()
		if s.turn != turn {
			s.mu.Unlock()
			return false
		}
		change()
		s.mu.Unlock()
		v.tell()
		return true
	}
	look := both{"Baktı", "Looked"}.in(s.lang)
	if !next(700*time.Millisecond, func() {
		s.current.Steps = []step{{Name: look, State: "working", Found: both{"dosyalarına bakıyor", "going through your files"}.in(s.lang)}}
	}) {
		return
	}
	v.say(id, "step", look)
	if !next(900*time.Millisecond, func() {
		s.current.Steps[0].State, s.current.Steps[0].Found = "done", both{"3 dosya bulundu.", "3 files found."}.in(s.lang)
	}) {
		return
	}
	v.say(id, "step", look)
	text := both{"Bu bir deneme yanıtı. **Gerçek bir iş yapılmadı**, yalnızca ekranın nasıl göründüğü sınanıyor.",
		"This is a test answer. **Nothing was really done**, it only shows how the screen looks."}.in(s.lang)
	for word := range strings.SplitAfterSeq(text, " ") {
		if !next(60*time.Millisecond, func() { s.current.Answer += word }) {
			return
		}
		v.say(id, "text", word)
	}
	if next(200*time.Millisecond, func() {
		s.state, s.word, s.current.State = "idle", both{"Hazır", "Ready"}, "done"
	}) {
		v.say(id, "done", "")
	}
}

func (v *service) Cancel(id string) *dbus.Error {
	s := v.stage
	s.mu.Lock()
	if s.current != nil && (s.current.ID == id || s.current.Pending != nil && s.current.Pending.ID == id) {
		s.turn++
		s.state, s.word, s.detail, s.pending = "idle", both{"Hazır", "Ready"}, both{}, 0
		s.current.State, s.current.Pending = "cancelled", nil
		s.current.Answer = both{"Durduruldu", "Stopped"}.in(s.lang)
		for i := range s.current.Steps {
			s.current.Steps[i].State = "done"
		}
	}
	for i := range s.events {
		if s.events[i].ID == id && s.events[i].State == "running" {
			s.events[i].State, s.events[i].Reason = "failed", "stopped"
			s.events[i].Detail = both{"Durduruldu.", "Stopped."}
		}
	}
	s.mu.Unlock()
	v.tell()
	v.flowChanged()
	v.say(id, "done", "")
	return nil
}

func (v *service) Undo(id string) (string, *dbus.Error) {
	time.Sleep(400 * time.Millisecond)
	err := v.stage.change(id, func(e *event) error {
		if e.Undo != "yes" {
			return errors.New("there is no way back from this")
		}
		e.State, e.Undo = "undone", "done"
		return nil
	})
	if err != nil {
		return "", refused("Failed", err)
	}
	v.flowChanged()
	return fmt.Sprintf(`{"status":"ok","ring":1,"output":"","reason":"","snapshot_id":%q,"undo_available":false}`, id), nil
}

func (v *service) Retry(id string) *dbus.Error {
	err := v.stage.change(id, func(e *event) error {
		e.State, e.Detail = "running", both{"Yeniden deneniyor.", "Trying again."}
		return nil
	})
	if err != nil {
		return refused("Unknown", err)
	}
	v.flowChanged()
	return nil
}

// Decide answers a question inside the session. What waits for the system screen is only withdrawn.
func (v *service) Decide(id string, allow bool) *dbus.Error {
	s := v.stage
	s.mu.Lock()
	if s.current == nil || s.current.Pending == nil || s.current.Pending.ID != id {
		s.mu.Unlock()
		return refused("Unknown", errors.New("nothing with this id waits"))
	}
	onScreen := s.current.Pending.Where == "approval"
	request := s.current.ID
	s.mu.Unlock()
	switch {
	case !allow:
		return v.Cancel(request)
	case onScreen:
		return v.OpenApproval()
	}
	if err := s.set("allowed"); err != nil {
		return refused("Failed", err)
	}
	v.tell()
	v.say(request, "done", "")
	return nil
}

func (v *service) OpenApproval() *dbus.Error { fmt.Println("approval screen"); return nil }

func (v *service) OpenAssistant() *dbus.Error {
	v.stage.mu.Lock()
	defer v.stage.mu.Unlock()
	if v.stage.shut {
		return refused("NotReady", errors.New("the assistant is not installed"))
	}
	fmt.Println("assistant")
	return nil
}

func (v *service) SetMood(mood string) *dbus.Error {
	if mood != "auto" && mood != "night" && mood != "day" {
		return refused("Invalid", fmt.Errorf("%q is no mood", mood))
	}
	v.stage.mu.Lock()
	v.stage.moodChoice = mood
	if mood != "auto" {
		v.stage.mood = mood
	}
	v.stage.mu.Unlock()
	v.tell()
	return nil
}

// control is for the person who takes the pictures, not part of the contract.
type control struct{ v *service }

func (c control) Scene(name string) *dbus.Error {
	if err := c.v.stage.set(name); err != nil {
		return refused("Invalid", err)
	}
	c.v.tell()
	c.v.flowChanged()
	c.v.say("", "step", "")
	if name == "download" {
		go c.v.download()
	}
	return nil
}

// Events makes the stream as long as wanted: 0 for a day without any, 1 for a computer that was just
// set up, more to see it scroll.
func (c control) Events(count int32) *dbus.Error {
	if count < 0 || count > 500 {
		return refused("Invalid", errors.New("between 0 and 500"))
	}
	c.v.stage.fill(int(count))
	c.v.flowChanged()
	return nil
}

// download brings the first event forward ten times a second, like haled does.
func (v *service) download() {
	s := v.stage
	s.mu.Lock()
	turn := s.turn
	s.mu.Unlock()
	for part := 0.1; part < 1; part += 0.005 {
		time.Sleep(100 * time.Millisecond)
		s.mu.Lock()
		if s.turn != turn || s.events[0].State != "running" {
			s.mu.Unlock()
			return
		}
		s.events[0].Progress = &progress{Part: part, Bytes: uint64(part * 412e6), Total: 412e6, Rate: 2060000, ETA: uint64((1 - part) * 200)}
		s.mu.Unlock()
		v.flowChanged()
	}
}

// Away makes the service leave the bus for so many milliseconds, or for good when that is 0.
func (c control) Away(ms int32) *dbus.Error {
	if ms < 0 || ms > 60000 {
		return refused("Invalid", errors.New("at most a minute"))
	}
	go func() {
		time.Sleep(20 * time.Millisecond) // the reply goes out first
		if _, err := c.v.conn.ReleaseName(busName); err != nil || ms == 0 {
			return
		}
		time.Sleep(time.Duration(ms) * time.Millisecond)
		_, _ = c.v.conn.RequestName(busName, dbus.NameFlagDoNotQueue)
	}()
	return nil
}
