package main

import (
	"encoding/json"
	"fmt"
	"maps"
	"slices"
	"sync"
	"time"
)

// both is a text in the two languages of Hale, as services hand it out.
type both struct {
	TR string `json:"tr"`
	EN string `json:"en"`
}

func (b both) in(lang string) string {
	if lang == "en" {
		return b.EN
	}
	return b.TR
}

type step struct {
	Name  string `json:"name"`
	Found string `json:"found"`
	State string `json:"state"`
}

type proposal struct {
	ID    string `json:"id"`
	Title string `json:"title"`
	Text  string `json:"text"`
	Where string `json:"where"` // here or approval
}

type request struct {
	ID      string    `json:"id"`
	Chat    string    `json:"chat"`
	Helper  string    `json:"assistant"`
	Ask     string    `json:"ask"`
	State   string    `json:"state"`
	Answer  string    `json:"answer"`
	Steps   []step    `json:"steps"`
	Pending *proposal `json:"pending"`
}

type event struct {
	ID     string `json:"id"`
	Time   int64  `json:"time"`
	Actor  string `json:"actor"`
	UID    int    `json:"uid"`
	Tool   string `json:"tool"`
	Action string `json:"action"`
	Title  both   `json:"title"`
	Detail both   `json:"detail"`
	State  string `json:"state"`
	Undo   string `json:"undo"`
	Reason string `json:"reason,omitempty"`
	Asked  *asked `json:"asked,omitempty"`

	Progress *progress `json:"progress,omitempty"`
}

type asked struct {
	Who   string `json:"who"`
	Known bool   `json:"known"`
	Path  string `json:"path"`
}

type progress struct {
	Part  float64 `json:"part"`
	Bytes uint64  `json:"bytes"`
	Total uint64  `json:"total"`
	Rate  uint64  `json:"rate"`
	ETA   uint64  `json:"eta"`
}

// stage holds everything the desktop can see.
type stage struct {
	mu         sync.Mutex
	lang       string
	mood       string
	moodChoice string
	state      string
	word       both
	detail     both
	step       int32
	steps      int32
	since      int64
	ready      bool
	configured bool
	shut       bool // the window of the assistant does not open
	pending    int32
	current    *request
	events     []event
	look       string // what the person changed, JSON
	usual      string // the mood without a design that fixes it
	chats      []*chat
	lastChat   string
	helpers    []helper
	goOn       bool // the word alone was said
	ended      time.Time
	album      int // how many pictures it takes with one question
	turn       int // grows with every question; an older script stops when it sees that
}

func newStage(mood, lang string) *stage {
	return &stage{mood: mood, moodChoice: "auto", lang: lang, events: story(time.Now()), chats: tales(lang, time.Now()), lastChat: "C1", album: 4, helpers: helpers()}
}

func sceneNames() []string {
	return slices.Sorted(maps.Keys(scenes))
}

// set brings a scene on the stage.
func (s *stage) set(name string) error {
	play, ok := scenes[name]
	if !ok {
		return fmt.Errorf("there is no scene %q", name)
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	s.turn++
	s.state, s.word, s.detail = "idle", both{"Hazır", "Ready"}, both{}
	s.step, s.steps, s.since, s.pending = 0, 0, 0, 0
	s.ready, s.configured, s.shut, s.current = true, true, false, nil
	s.events = story(time.Now())
	play(s)
	if s.current != nil && s.current.Chat == "" {
		// a scene goes on in the chat about the network, which has its question then
		s.current.Chat, s.lastChat = "C2", "C2"
		s.chats = tales(s.lang, time.Now())
	}
	if s.current != nil && (s.state == "working" || s.state == "waiting") {
		if c := s.find(s.current.Chat); c != nil {
			c.Messages = append(c.Messages, message{From: "you", Text: s.current.Ask, Time: time.Now().UnixMilli()})
		}
	}
	return nil
}

// fill leaves so many events; what the story does not have is told once more, a week earlier each time.
func (s *stage) fill(count int) {
	s.mu.Lock()
	defer s.mu.Unlock()
	now := time.Now()
	if count == 1 {
		s.events = []event{{ID: "N1", Time: now.UnixMilli(), Actor: "system", UID: 1000, Title: both{"Hale kuruldu", "Hale was installed"},
			Detail: both{"Bilgisayarın kullanıma hazır.", "Your computer is ready."}, State: "done", Undo: "no"}}
		return
	}
	s.events = nil
	for week := 0; len(s.events) < count; week++ {
		for _, e := range story(now.AddDate(0, 0, -7*week)) {
			if len(s.events) == count {
				break
			}
			e.ID = fmt.Sprintf("%s-%d", e.ID, week)
			s.events = append(s.events, e)
		}
	}
}

func (s *stage) currentJSON() string {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.current == nil { // as the real one says it
		return `{"id":"","chat":"","assistant":"","ask":"","state":"","answer":"","steps":[],"pending":null}`
	}
	text, err := json.Marshal(s.current)
	if err != nil {
		return "{}"
	}
	return string(text)
}

// flow lists the newest events older than before, at most limit of them.
func (s *stage) flow(limit int32, before int64) string {
	s.mu.Lock()
	defer s.mu.Unlock()
	found := []event{}
	for _, e := range s.events {
		if len(found) >= int(limit) {
			break
		}
		if before == 0 || e.Time < before {
			found = append(found, e)
		}
	}
	text, err := json.Marshal(found)
	if err != nil {
		return "[]"
	}
	return string(text)
}

// change finds an event and lets edit look at it.
func (s *stage) change(id string, edit func(*event) error) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	for i := range s.events {
		if s.events[i].ID == id {
			return edit(&s.events[i])
		}
	}
	return fmt.Errorf("there is no event %q", id)
}
