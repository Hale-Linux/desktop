package main

import (
	"encoding/json"
	"testing"
	"time"
)

func TestEveryScene(t *testing.T) {
	for _, name := range sceneNames() {
		for _, lang := range []string{"tr", "en"} {
			s := newStage("night", lang)
			if err := s.set(name); err != nil {
				t.Fatal(err)
			}
			var current map[string]any
			if err := json.Unmarshal([]byte(s.currentJSON()), &current); err != nil {
				t.Errorf("%s: %v", name, err)
			}
			if s.state == "working" && (current["id"] == nil || current["steps"] == nil) {
				t.Errorf("%s: the running request is not described", name)
			}
		}
	}
	if err := newStage("night", "tr").set("nonsense"); err == nil {
		t.Error("an unknown scene was accepted")
	}
}

func TestStoryIsNewestFirst(t *testing.T) {
	for _, hour := range []int{0, 3, 9, 23} {
		events := story(time.Date(2026, 12, 24, hour, 30, 0, 0, time.Local))
		for i := 1; i < len(events); i++ {
			if events[i].Time > events[i-1].Time {
				t.Errorf("at %d.30: %q is newer than the entry above it", hour, events[i].Title.TR)
			}
		}
	}
}

func TestFlowPages(t *testing.T) {
	s := newStage("night", "tr")
	var first, second []event
	if err := json.Unmarshal([]byte(s.flow(4, 0)), &first); err != nil || len(first) != 4 {
		t.Fatalf("first page: %d entries, %v", len(first), err)
	}
	if err := json.Unmarshal([]byte(s.flow(40, first[3].Time)), &second); err != nil {
		t.Fatal(err)
	}
	if len(first)+len(second) != len(s.events) || second[0].ID == first[3].ID {
		t.Errorf("the pages do not fit together: %d and %d of %d", len(first), len(second), len(s.events))
	}
}

func TestEveryEntryHasBothLanguages(t *testing.T) {
	s := newStage("night", "tr")
	if err := s.set("done"); err != nil {
		t.Fatal(err)
	}
	for _, e := range s.events {
		if e.Title.TR == "" || e.Title.EN == "" || (e.Detail.TR == "") != (e.Detail.EN == "") {
			t.Errorf("%s: a language is missing", e.ID)
		}
	}
	if s.events[0].Reason != s.current.Ask {
		t.Error("the change cannot be found from the request that made it")
	}
}

func TestDesignFixesTheMood(t *testing.T) {
	s := newStage("night", "tr")
	for _, step := range []struct{ design, mood string }{{`{"look": "day"}`, "day"}, {`{"look": "auto"}`, "night"}, {`{"look": "day"}`, "day"}, {"broken", "night"}, {"", "night"}} {
		s.wear(step.design)
		if s.mood != step.mood || s.look != step.design {
			t.Errorf("%s: %s, %s", step.design, s.mood, s.look)
		}
	}
}
