package widget

import (
	"bytes"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"
	"unicode"
)

// What became of a widget.
const (
	Running = "running"
	Failed  = "failed"  // it could not be loaded, or made a mistake
	Stopped = "stopped" // left out, because it stopped the others more than once
)

// Trouble is the last mistake of a widget. The text can hold what the widget itself wrote.
type Trouble struct {
	Text string `json:"text"`
	File string `json:"file"`
	Line int    `json:"line"`
	Time int64  `json:"time"`
}

// State is what widgets.json says about one widget. It belongs to the source with this hash.
type State struct {
	Hash  string   `json:"hash"`
	State string   `json:"state"`
	Error *Trouble `json:"error"`
}

// Book is widgets.json, which hale-design reads for the assistant.
type Book struct {
	path string
	mu   sync.Mutex
	all  map[string]State
}

// OpenBook reads what is known from before; a broken file is an empty one.
func OpenBook(path string) *Book {
	b := &Book{path: path, all: map[string]State{}}
	if data, err := readSome(path, mostLook); err == nil && json.Unmarshal(data, &b.all) != nil || b.all == nil {
		b.all = map[string]State{}
	}
	return b
}

// Of gives the state of a widget, if it belongs to this source.
func (b *Book) Of(id, hash string) (State, bool) {
	b.mu.Lock()
	defer b.mu.Unlock()
	s, ok := b.all[id]
	return s, ok && s.Hash == hash
}

// Set writes down a state. The first mistake of a source stays, because the ones after it often follow from it;
// only being stopped is worth more.
func (b *Book) Set(id, hash, state string, trouble *Trouble) error {
	b.mu.Lock()
	defer b.mu.Unlock()
	old, had := b.all[id]
	had = had && old.Hash == hash
	if trouble != nil {
		trouble.Text = plain(trouble.Text, 500)
		trouble.File = plain(trouble.File, 80)
		if trouble.Time == 0 {
			trouble.Time = time.Now().UnixMilli()
		}
		if had && old.Error != nil && state != Stopped {
			trouble, state = old.Error, old.State
		}
	}
	if had && old.State == state && (trouble == nil && old.Error == nil || trouble == old.Error) {
		return nil
	}
	b.all[id] = State{Hash: hash, State: state, Error: trouble}
	return b.write()
}

// Keep forgets every widget that is not in the design any more.
func (b *Book) Keep(ids map[string]bool) error {
	b.mu.Lock()
	defer b.mu.Unlock()
	changed := false
	for id := range b.all {
		if !ids[id] {
			delete(b.all, id)
			changed = true
		}
	}
	if !changed {
		return nil
	}
	return b.write()
}

func (b *Book) write() error {
	data, err := json.MarshalIndent(b.all, "", "  ")
	if err != nil {
		return err
	}
	return Replace(b.path, append(data, '\n'))
}

// Replace writes a file in one step.
func Replace(path string, data []byte) error {
	if old, err := os.ReadFile(path); err == nil && bytes.Equal(old, data) {
		return nil
	}
	if err := os.MkdirAll(filepath.Dir(path), 0o700); err != nil {
		return err
	}
	file, err := os.CreateTemp(filepath.Dir(path), "."+filepath.Base(path)+"-")
	if err != nil {
		return err
	}
	defer os.Remove(file.Name())
	if _, err = file.Write(data); err != nil {
		file.Close()
		return err
	}
	if err := file.Close(); err != nil {
		return err
	}
	return os.Rename(file.Name(), path)
}

func plain(text string, most int) string {
	text = strings.Map(func(r rune) rune {
		if unicode.IsSpace(r) {
			return ' '
		}
		if !unicode.IsPrint(r) {
			return -1
		}
		return r
	}, strings.ToValidUTF8(text, ""))
	if runes := []rune(text); len(runes) > most {
		text = string(runes[:most])
	}
	return text
}
