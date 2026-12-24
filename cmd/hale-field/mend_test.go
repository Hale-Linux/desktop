package main

import (
	"context"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
	"time"

	"github.com/godbus/dbus/v5"
)

// plasma answers one after the other and keeps what it was asked.
type plasma struct {
	answers []string
	asked   []string
}

func (p *plasma) EvaluateScript(script string) (string, *dbus.Error) {
	p.asked = append(p.asked, script)
	said := p.answers[min(len(p.asked), len(p.answers))-1]
	if said == "error" {
		return "", dbus.MakeFailedError(os.ErrInvalid)
	}
	return said, nil
}

func TestMend(t *testing.T) {
	for _, c := range []struct {
		name    string
		answers []string
		had     bool
		found   string
		asked   int
		marked  bool
		fails   bool
	}{
		{name: "nothing to do", answers: []string{"whole\n"}, found: "whole", asked: 1, marked: true},
		{name: "put back", answers: []string{"mended"}, had: true, found: "mended", asked: 1, marked: true},
		{name: "a desktop of one's own", answers: []string{"other"}, found: "other", asked: 1},
		{name: "Plasma is still starting", answers: []string{"error", "wait", "whole"}, found: "whole", asked: 3, marked: true},
		{name: "nothing helps", answers: []string{"wait"}, asked: tries, fails: true},
		{name: "a script error", answers: []string{"Error: x at line 3"}, asked: 1, fails: true},
	} {
		t.Run(c.name, func(t *testing.T) {
			connect := startBus(t)
			there, here := connect(), connect()
			p := &plasma{answers: c.answers}
			if err := there.ExportMethodTable(map[string]any{"evaluateScript": p.EvaluateScript}, shellPath, "org.kde.PlasmaShell"); err != nil {
				t.Fatal(err)
			}
			if _, err := there.RequestName(shell, dbus.NameFlagDoNotQueue); err != nil {
				t.Fatal(err)
			}
			mark := filepath.Join(t.TempDir(), "hale", "strip")
			if c.had {
				if err := os.MkdirAll(filepath.Dir(mark), 0o700); err != nil {
					t.Fatal(err)
				}
				if err := os.WriteFile(mark, nil, 0o600); err != nil {
					t.Fatal(err)
				}
			}
			found, err := mend(context.Background(), here, mark, time.Millisecond)
			if found != c.found || (err != nil) != c.fails || len(p.asked) != c.asked {
				t.Fatalf("found %q, error %v, asked %d times", found, err, len(p.asked))
			}
			if _, err := os.Stat(mark); (err == nil) != c.marked {
				t.Fatalf("marked: %v", err)
			}
			if want := map[bool]string{true: "had = true", false: "had = false"}[c.had]; !strings.Contains(p.asked[0], want) {
				t.Fatal("the script does not know whether there was a strip")
			}
			// a missing strip is replaced only when waiting did not help
			for i, script := range p.asked {
				if strings.Contains(script, "last = true") != (i == tries-1) {
					t.Fatalf("try %d", i+1)
				}
			}
		})
	}
}

// The corner that was put back shows and hides what that of a new person does.
func TestCornerAsInANewLayout(t *testing.T) {
	layout, err := os.ReadFile("../../layout/layout-templates/org.halelinux.strip.layout/contents/layout.js")
	if err != nil {
		t.Fatal(err)
	}
	setting := regexp.MustCompile(`writeConfig\("(\w+)", (\[[^\]]*\]|[^)]*)\)`)
	settings := func(script string) map[string]string {
		all := map[string]string{}
		for _, m := range setting.FindAllStringSubmatch(script, -1) {
			all[m[1]] = strings.Join(strings.Fields(m[2]), "")
		}
		return all
	}
	first, mended := settings(string(layout)), settings(mendScript)
	if len(first) < 4 {
		t.Fatalf("only %v found in the layout", first)
	}
	for name, value := range first {
		if mended[name] != value {
			t.Errorf("%s is %q for a new person and %q after mending", name, value, mended[name])
		}
	}
}
