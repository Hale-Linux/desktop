package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"slices"
	"strings"
	"time"

	"github.com/godbus/dbus/v5"
)

// helper is an assistant the person can talk to.
type helper struct {
	ID    string `json:"id"`
	Name  string `json:"name"`
	State string `json:"state"`
	Main  bool   `json:"main"`
}

func helpers() []helper {
	return []helper{{"memo", "Memo", "ready", true}, {"claude-code", "Claude", "ready", false}, {"codex", "Codex", "sign-in", false}, {"gemini", "Gemini", "missing", false}}
}

func (s *stage) helper(id string) *helper {
	at := slices.IndexFunc(s.helpers, func(h helper) bool { return h.ID == id })
	if at < 0 {
		return nil
	}
	return &s.helpers[at]
}

func (s *stage) main() string {
	for _, h := range s.helpers {
		if h.Main {
			return h.ID
		}
	}
	return "memo"
}

// listed is whose chat it is in the lists. When Memo thinks with another one itself, its name says
// so, and its chats go by that one.
func (s *stage) listed(c *chat) string {
	if own := s.helper("memo"); own != nil && c.helper() == "memo" {
		for _, h := range s.helpers {
			if own.Name == "Memo ("+h.Name+")" {
				return h.ID
			}
		}
	}
	return c.helper()
}

func (s *stage) helperList() string {
	out, _ := json.Marshal(s.helpers)
	return string(out)
}

func (v *service) SetAssistant(id string) *dbus.Error {
	s := v.stage
	s.mu.Lock()
	h := s.helper(id)
	if h == nil || h.State != "ready" {
		s.mu.Unlock()
		if h == nil {
			return refused("Unknown", errors.New("there is no such assistant"))
		}
		return refused("NotReady", errors.New("it cannot be used yet"))
	}
	for i := range s.helpers {
		s.helpers[i].Main = s.helpers[i].ID == id
	}
	s.mu.Unlock()
	v.tell()
	return nil
}

func (v *service) PrepareAssistant(id string) *dbus.Error {
	v.stage.mu.Lock()
	defer v.stage.mu.Unlock()
	if v.stage.helper(id) == nil {
		return refused("Unknown", errors.New("there is no such assistant"))
	}
	fmt.Println("prepare", id)
	return nil
}

func (v *service) AskWith(assistant, text string, pictures []string) (string, *dbus.Error) {
	v.stage.mu.Lock()
	h := v.stage.helper(assistant)
	unknown, ready := h == nil, h != nil && h.State == "ready"
	v.stage.mu.Unlock()
	switch {
	case unknown:
		return "", refused("Unknown", errors.New("there is no such assistant"))
	case !ready:
		return v.missed(text), nil
	}
	return v.ask(assistant, "", strings.TrimSpace(text), pictures)
}

// missed is a question that never reaches its assistant: it ends with a sentence and without a chat.
func (v *service) missed(text string) string {
	s := v.stage
	s.mu.Lock()
	s.turn++
	id := fmt.Sprintf("R%d", 100+s.turn)
	s.state, s.word, s.since = "working", both{"Düşünüyor", "Thinking"}, time.Now().UnixMilli()
	s.current = &request{ID: id, Ask: text, State: "working"}
	turn := s.turn
	s.mu.Unlock()
	v.tell()
	go func() {
		time.Sleep(200 * time.Millisecond)
		s.mu.Lock()
		if s.turn != turn {
			s.mu.Unlock()
			return
		}
		s.state, s.word = "idle", both{"Hazır", "Ready"}
		s.current.State, s.current.Answer = "failed", both{"Bu yardımcıya henüz giriş yapılmadı.", "This assistant is not signed in yet."}.in(s.lang)
		answer := s.current.Answer
		s.mu.Unlock()
		v.tell()
		v.say(id, "error", answer)
	}()
	return id
}

// Assistants plays another list, as JSON.
func (c control) Assistants(list string) *dbus.Error {
	var all []helper
	if err := json.Unmarshal([]byte(list), &all); err != nil {
		return refused("Invalid", err)
	}
	c.v.stage.mu.Lock()
	c.v.stage.helpers = all
	c.v.stage.mu.Unlock()
	c.v.tell()
	return nil
}
