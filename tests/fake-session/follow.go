package main

import (
	"encoding/json"
	"os"
	"path/filepath"
	"time"
)

// follow hands over the design that hale-design writes, as the real service does, so that its own
// scenes show what a person would see. Without such a file nothing changes.
func (v *service) follow() {
	folder, err := os.UserConfigDir()
	if err != nil {
		return
	}
	last := ""
	for range time.Tick(300 * time.Millisecond) {
		written, err := os.ReadFile(filepath.Join(folder, "hale/look.json"))
		if err != nil && !os.IsNotExist(err) || string(written) == last {
			continue
		}
		last = string(written)
		v.stage.wear(last)
		v.tell()
	}
}

// wear puts a design on, with the time of day it was made for; "" takes it off.
func (s *stage) wear(design string) {
	var said struct {
		Look string `json:"look"`
	}
	_ = json.Unmarshal([]byte(design), &said)
	s.mu.Lock()
	defer s.mu.Unlock()
	s.look = design
	if s.usual == "" {
		s.usual = s.mood
	}
	s.mood = s.usual
	if said.Look == "night" || said.Look == "day" {
		s.mood = said.Look
	}
}
