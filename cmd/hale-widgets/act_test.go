package main

import (
	"encoding/json"
	"strings"
	"testing"
	"time"
)

func TestActsNeedAPress(t *testing.T) {
	done := make(chan string, 200)
	h := &hands{failed: func() {}, wrote: map[string][]time.Time{},
		keep: func(id, name string, v json.RawMessage) error {
			done <- "keep " + id + " " + name + " " + string(v)
			return nil
		},
		run: func(in []byte, p string, args ...string) error {
			done <- p + " " + strings.Join(args, " ") + " " + string(in)
			return nil
		},
		ask: func(text string) error { done <- "ask " + text; return nil }}
	g := &group{ids: []string{"saat"}}
	for _, one := range []struct {
		s    said
		want string
	}{
		{said{Op: "keep", ID: "saat", Name: "n", Value: []byte("1")}, "keep saat n 1"},
		{said{Op: "keep", ID: "other", Name: "n", Value: []byte("1")}, ""},
		{said{Op: "open", ID: "saat", Name: "org.kde.dolphin.desktop"}, "kstart --application org.kde.dolphin.desktop "},
		{said{Op: "open", ID: "saat", Name: "--help"}, ""},
		{said{Op: "open", ID: "saat", Name: "../x.desktop"}, ""},
		{said{Op: "open", ID: "saat", Name: "/bin/sh"}, ""},
		{said{Op: "ask", ID: "saat", Text: " süt\nal\x1b[2J "}, "ask süt al[2J "},
		{said{Op: "ask", ID: "saat", Text: "\n"}, ""},
		{said{Op: "place", ID: "saat", Place: []byte(`{"anchor":"left","x":1,"y":2,"width":3,"height":4,"path":"/x"}`)},
			`hale-design apply {"widgets":{"saat":{"anchor":"left","x":1,"y":2,"width":3,"height":4}}}`},
		{said{Op: "place", ID: "saat", Place: []byte(`[]`)}, ""},
		{said{Op: "remove", ID: "saat"}, `hale-design apply {"widgets":{"saat":null}}`},
		{said{Op: "remove", ID: "other"}, ""},
		{said{Op: "explode", ID: "saat"}, ""},
	} {
		for _, pressed := range []bool{true, false} {
			h.act(g, one.s, func(time.Duration) bool { return pressed })
			want := one.want
			if !pressed && one.s.Op != "keep" {
				want = ""
			}
			got := ""
			select {
			case got = <-done:
			case <-time.After(map[bool]time.Duration{true: 2 * time.Second, false: 5 * time.Millisecond}[want != ""]):
			}
			if got != want {
				t.Errorf("%+v, pressed %v: %q, want %q", one.s, pressed, got, want)
			}
		}
	}
	for range 100 {
		h.act(g, said{Op: "keep", ID: "saat", Name: "n", Value: []byte("1")}, nil)
	}
	if n := len(done); n > 60 {
		t.Errorf("%d values were kept at once", n)
	}
	if got := sentence(strings.Repeat("ş", 900)); len([]rune(got)) != mostAsk {
		t.Errorf("a long text has %d characters", len([]rune(got)))
	}
}

func TestTheSandboxHasNoHome(t *testing.T) {
	args := strings.Join(arguments("/usr/libexec/hale/hale-widgets", "/usr/bin/qml6", "/home/x/.local/share/hale/design/widgets", "/run/user/1000/s", []string{"LANG=tr_TR.UTF-8"}), " ")
	for _, want := range []string{"--unshare-all", "--clearenv", "--disable-userns", "--cap-drop ALL", "--new-session", "--die-with-parent", "--remount-ro /", "--setenv LANG tr_TR.UTF-8",
		"--ro-bind /home/x/.local/share/hale/design/widgets /widgets"} {
		if !strings.Contains(args, want) {
			t.Errorf("%s is missing", want)
		}
	}
	for _, no := range []string{"--share-net", "--bind ", "--dev-bind", "/dev/dri", "DBUS", "--ro-bind /home/x ", "--ro-bind /etc /etc"} {
		if strings.Contains(args, no) {
			t.Errorf("%s must not be there", no)
		}
	}
}
