// Package widget reads what a design says about widgets, and keeps what became of them.
package widget

import (
	"encoding/json"
	"errors"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"slices"
)

const (
	// Most is how many widgets one desktop can have.
	Most         = 12
	mostLook     = 1 << 20
	mostManifest = 16 << 10
)

var (
	// Name is what a widget can be called.
	Name    = regexp.MustCompile(`^[a-z][a-z0-9-]{0,31}$`)
	digest  = regexp.MustCompile(`^[0-9a-f]{64}$`)
	anchors = []string{"top-left", "top", "top-right", "left", "center", "right", "bottom-left", "bottom", "bottom-right"}
	// Free is the data that needs no permission of the person.
	Free = []string{"time", "battery", "cpu", "memory", "disk", "net", "volume"}
)

// Placed is one widget as look.json lists it.
type Placed struct {
	ID     string          `json:"id"`
	Hash   string          `json:"hash"`
	Path   string          `json:"path"`
	Anchor string          `json:"anchor"`
	X      int             `json:"x"`
	Y      int             `json:"y"`
	Width  int             `json:"width"`
	Height int             `json:"height"`
	Layer  string          `json:"layer"`
	Hidden bool            `json:"hidden"`
	Form   json.RawMessage `json:"form,omitempty"`

	Manifest Manifest `json:"manifest"`
	// Stopped widgets are shown as a sentence only.
	Stopped bool `json:"stopped"`
}

// Manifest is the widget.json of a source.
type Manifest struct {
	Title struct {
		TR string `json:"tr"`
		EN string `json:"en"`
	} `json:"title"`
	Data  []string `json:"data"`
	Every int      `json:"every"`
	// Seconds is for a clock that shows them: the frame counts them itself.
	Seconds bool `json:"seconds"`
	Clicks  bool `json:"clicks"`
	Size    struct {
		Least struct {
			Width  int `json:"width"`
			Height int `json:"height"`
		} `json:"least"`
	} `json:"size"`
}

// Large says whether a widget is larger than what may lie above windows.
func (p Placed) Large(width, height int) bool { return p.Width > width || p.Height > height }

// Look is the finished design.
type Look struct {
	Widgets []Placed
	// Raw is the whole design for whoever draws, without the list of widgets.
	Raw json.RawMessage
}

// ReadLook reads look.json. A file that does not exist is a design without widgets. store is the folder
// in which all sources lie; whatever points elsewhere is left out.
func ReadLook(path, store string) (Look, error) {
	data, err := readSome(path, mostLook)
	if errors.Is(err, os.ErrNotExist) {
		return Look{Raw: json.RawMessage("{}")}, nil
	}
	if err != nil {
		return Look{}, err
	}
	all := map[string]json.RawMessage{}
	if err := json.Unmarshal(data, &all); err != nil {
		return Look{}, err
	}
	var listed []json.RawMessage
	if raw, ok := all["widgets"]; ok {
		if err := json.Unmarshal(raw, &listed); err != nil {
			return Look{}, err
		}
	}
	delete(all, "widgets")
	look := Look{}
	if look.Raw, err = json.Marshal(all); err != nil {
		return Look{}, err
	}
	large := false
	for _, raw := range listed {
		p := Placed{}
		if json.Unmarshal(raw, &p) != nil || !p.fits(store) || p.Hidden || len(look.Widgets) == Most {
			continue
		}
		if slices.ContainsFunc(look.Widgets, func(o Placed) bool { return o.ID == p.ID }) {
			continue
		}
		if p.Large(900, 700) {
			if p.Layer == "above" || large {
				p.Width, p.Height = min(p.Width, 900), min(p.Height, 700)
			} else {
				large = true
			}
		}
		p.Manifest = readManifest(p.Path)
		look.Widgets = append(look.Widgets, p)
	}
	return look, nil
}

func (p *Placed) fits(store string) bool {
	if !Name.MatchString(p.ID) || !digest.MatchString(p.Hash) || p.Path != filepath.Join(store, p.Hash) || !slices.Contains(anchors, p.Anchor) {
		return false
	}
	if p.Layer != "above" {
		p.Layer = "desktop"
	}
	p.Width, p.Height = max(40, min(p.Width, 16384)), max(24, min(p.Height, 16384))
	p.X, p.Y = max(-16384, min(p.X, 16384)), max(-16384, min(p.Y, 16384))
	return true
}

// readManifest reads what a source says about itself. hale-design has checked it; what is broken all the
// same becomes a widget without data.
func readManifest(folder string) Manifest {
	m := Manifest{}
	if data, err := readSome(filepath.Join(folder, "widget.json"), mostManifest); err != nil || json.Unmarshal(data, &m) != nil {
		m = Manifest{}
	}
	m.Data = slices.DeleteFunc(m.Data, func(name string) bool { return !slices.Contains(Free, name) })
	if m.Every == 0 {
		m.Every = 2
	}
	m.Every = max(1, min(m.Every, 3600))
	return m
}

func readSome(path string, most int64) ([]byte, error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer file.Close()
	if info, err := file.Stat(); err != nil || !info.Mode().IsRegular() {
		return nil, errors.Join(err, errors.New(path+" is not a file"))
	}
	data, err := io.ReadAll(io.LimitReader(file, most+1))
	if err == nil && int64(len(data)) > most {
		err = errors.New(path + " is too large")
	}
	return data, err
}
