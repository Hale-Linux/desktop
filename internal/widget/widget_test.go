package widget

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func write(t *testing.T, path, text string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(path, []byte(text), 0o644); err != nil {
		t.Fatal(err)
	}
}

func entry(store, id string, more string) string {
	hash := fmt.Sprintf("%064x", id)
	return fmt.Sprintf(`{"id": %q, "hash": %q, "path": %q, "anchor": "top-right", "x": 24, "y": 24, "width": 260, "height": 130, "layer": "desktop"%s}`,
		id, hash, filepath.Join(store, hash), more)
}

func read(t *testing.T, store string, entries ...string) []Placed {
	t.Helper()
	path := filepath.Join(t.TempDir(), "look.json")
	write(t, path, `{"version": 1, "radius": 5, "widgets": [`+strings.Join(entries, ",")+`]}`)
	look, err := ReadLook(path, store)
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(look.Raw), "widgets") || !strings.Contains(string(look.Raw), "radius") {
		t.Errorf("the design without its widgets: %s", look.Raw)
	}
	return look.Widgets
}

func TestReadLook(t *testing.T) {
	store := t.TempDir()
	write(t, filepath.Join(store, fmt.Sprintf("%064x", "saat"), "widget.json"),
		`{"title": {"tr": "Saat"}, "data": ["time", "calendar", "cpu"], "every": 0, "allows": ["host:example.org"], "new": 1}`)
	got := read(t, store, entry(store, "saat", ""), entry(store, "gizli", `, "hidden": true`), entry(store, "saat", ""))
	if len(got) != 1 || strings.Join(got[0].Manifest.Data, " ") != "time cpu" || got[0].Manifest.Every != 2 || got[0].Manifest.Title.TR != "Saat" {
		t.Fatalf("%+v", got)
	}
	for name, bad := range map[string]string{
		"path elsewhere": strings.Replace(entry(store, "a", ""), store, "/etc", 1),
		"path upwards":   strings.Replace(entry(store, "a", ""), store, store+"/..", 1),
		"name":           entry(store, "../a", ""),
		"anchor":         strings.Replace(entry(store, "a", ""), "top-right", "somewhere", 1),
		"hash":           strings.Replace(entry(store, "a", ""), `"hash": "0`, `"hash": "x`, 1),
		"kind":           `{"id": 5}`, "nothing": `null`,
	} {
		if got := read(t, store, bad, entry(store, "b", "")); len(got) != 1 || got[0].ID != "b" {
			t.Errorf("%s: %+v", name, got)
		}
	}
	var many []string
	for i := range 20 {
		many = append(many, entry(store, fmt.Sprintf("w%d", i), ""))
	}
	if got := read(t, store, many...); len(got) != Most {
		t.Errorf("%d widgets", len(got))
	}
}

func TestOnlyOneLarge(t *testing.T) {
	store := t.TempDir()
	large := func(id, more string) string {
		return strings.Replace(entry(store, id, more), `"width": 260`, `"width": 1920`, 1)
	}
	got := read(t, store, strings.Replace(large("a", ""), "desktop", "above", 1), large("b", ""), large("c", ""))
	if len(got) != 3 || got[0].Width != 900 || got[1].Width != 1920 || got[2].Width != 900 {
		t.Errorf("%+v", got)
	}
}

func TestReadLookFails(t *testing.T) {
	folder := t.TempDir()
	if look, err := ReadLook(filepath.Join(folder, "none"), folder); err != nil || len(look.Widgets) != 0 {
		t.Errorf("no design: %v", err)
	}
	for name, text := range map[string]string{"half": `{"widgets": [`, "kind": `{"widgets": 5}`, "huge": `{"a": "` + strings.Repeat("x", mostLook) + `"}`} {
		path := filepath.Join(folder, name)
		write(t, path, text)
		if _, err := ReadLook(path, folder); err == nil {
			t.Errorf("%s was read", name)
		}
	}
}

func TestBook(t *testing.T) {
	path := filepath.Join(t.TempDir(), "hale", "widgets.json")
	b := OpenBook(path)
	b.Set("saat", "h1", Running, nil)
	b.Set("saat", "h1", Failed, &Trouble{Text: "first\x1b\n" + strings.Repeat("x", 900), File: "main.qml", Line: 3})
	b.Set("saat", "h1", Failed, &Trouble{Text: "second"})
	b = OpenBook(path)
	got, ok := b.Of("saat", "h1")
	if !ok || got.State != Failed || !strings.HasPrefix(got.Error.Text, "first ") || len(got.Error.Text) != 500 || got.Error.Time == 0 {
		t.Errorf("%+v", got)
	}
	b.Set("saat", "h1", Stopped, &Trouble{Text: "loop"})
	if got, _ := b.Of("saat", "h1"); got.State != Stopped || got.Error.Text != "loop" {
		t.Errorf("stopped: %+v", got)
	}
	if _, ok := b.Of("saat", "h2"); ok {
		t.Error("the state of an old source was given for a new one")
	}
	b.Set("saat", "h2", Running, nil)
	if got, _ := b.Of("saat", "h2"); got.State != Running || got.Error != nil {
		t.Errorf("repaired: %+v", got)
	}
	b.Keep(map[string]bool{})
	if data, _ := os.ReadFile(path); strings.TrimSpace(string(data)) != "{}" {
		t.Errorf("after all are gone: %s", data)
	}
	write(t, path, "broken")
	if err := OpenBook(path).Set("a", "h", Running, nil); err != nil {
		t.Error(err)
	}
}

func TestKept(t *testing.T) {
	k := &Kept{Folder: filepath.Join(t.TempDir(), "values")}
	if string(k.All("saat")) != "{}" {
		t.Error("nothing is kept yet")
	}
	if err := k.Put("saat", "items", json.RawMessage(`[1, 2]`)); err != nil {
		t.Fatal(err)
	}
	if string(k.All("saat")) != `{"items":[1,2]}` || string(k.All("other")) != "{}" {
		t.Errorf("%s", k.All("saat"))
	}
	for _, bad := range [][3]string{{"../x", "a", "1"}, {"saat", "a b", "1"}, {"saat", "a", "{"}, {"saat", "a", ""}, {"saat", "a", `"` + strings.Repeat("x", mostKept) + `"`}} {
		if k.Put(bad[0], bad[1], json.RawMessage(bad[2])) == nil {
			t.Errorf("%.30v was kept", bad)
		}
	}
	k.Put("saat", "items", json.RawMessage("null"))
	if string(k.All("saat")) != "{}" {
		t.Errorf("forgotten, but still there: %s", k.All("saat"))
	}
}
