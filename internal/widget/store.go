package widget

import (
	"encoding/json"
	"errors"
	"path/filepath"
	"regexp"
	"sync"
)

const (
	mostKept = 64 << 10 // of one widget
	mostKeys = 200
)

var key = regexp.MustCompile(`^[A-Za-z][A-Za-z0-9_]{0,63}$`)

// Kept is what widgets remember: a file for each, in a folder that no widget can reach.
type Kept struct {
	Folder string
	mu     sync.Mutex
}

// All gives what a widget has kept.
func (k *Kept) All(id string) json.RawMessage {
	k.mu.Lock()
	defer k.mu.Unlock()
	data, _ := json.Marshal(k.read(id))
	return data
}

func (k *Kept) read(id string) map[string]json.RawMessage {
	values := map[string]json.RawMessage{}
	if data, err := readSome(k.file(id), 2*mostKept); err == nil && json.Unmarshal(data, &values) != nil || values == nil {
		return map[string]json.RawMessage{}
	}
	return values
}

func (k *Kept) file(id string) string { return filepath.Join(k.Folder, id+".json") }

// Put keeps one value; null forgets it.
func (k *Kept) Put(id, name string, value json.RawMessage) error {
	if !Name.MatchString(id) || !key.MatchString(name) || !json.Valid(value) {
		return errors.New("this cannot be kept")
	}
	k.mu.Lock()
	defer k.mu.Unlock()
	values := k.read(id)
	if string(value) == "null" {
		delete(values, name)
	} else {
		values[name] = value
	}
	data, err := json.Marshal(values)
	if err != nil {
		return err
	}
	if len(data) > mostKept || len(values) > mostKeys {
		return errors.New("a widget can keep 64 KB")
	}
	return Replace(k.file(id), data)
}
