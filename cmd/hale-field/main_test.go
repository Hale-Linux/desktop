package main

import (
	"bufio"
	"context"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/godbus/dbus/v5"
)

const config = `<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig><listen>unix:dir=DIR</listen><auth>EXTERNAL</auth>
<policy context="default"><allow user="*"/><allow own="*"/><allow send_type="method_call"/><allow send_type="signal"/>
<allow send_requested_reply="true" send_type="method_return"/><allow send_requested_reply="true" send_type="error"/>
<allow receive_type="method_call"/><allow receive_type="method_return"/><allow receive_type="error"/><allow receive_type="signal"/></policy>
</busconfig>`

// startBus gives the test a message bus of its own and returns a function that connects to it.
func startBus(t *testing.T) func() *dbus.Conn {
	t.Helper()
	program, err := exec.LookPath("dbus-daemon")
	if err != nil {
		t.Skip("there is no dbus-daemon here")
	}
	dir, err := os.MkdirTemp("", "bus") // t.TempDir can be too long for a socket
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { os.RemoveAll(dir) })
	file := filepath.Join(dir, "bus.conf")
	if err := os.WriteFile(file, []byte(strings.Replace(config, "DIR", dir, 1)), 0o600); err != nil {
		t.Fatal(err)
	}
	cmd := exec.Command(program, "--config-file="+file, "--print-address=1", "--nofork", "--nopidfile")
	out, err := cmd.StdoutPipe()
	if err != nil {
		t.Fatal(err)
	}
	if err := cmd.Start(); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = cmd.Process.Kill(); _ = cmd.Wait() })
	address, err := bufio.NewReader(out).ReadString('\n')
	if err != nil {
		t.Fatal(err)
	}
	return func() *dbus.Conn {
		conn, err := dbus.Connect(strings.TrimSpace(address))
		if err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() { conn.Close() })
		return conn
	}
}

// startShell plays Plasma. The channel gets what arrives there, in its order.
func startShell(t *testing.T, conn *dbus.Conn) <-chan string {
	t.Helper()
	seen := make(chan string, 20)
	signals := make(chan *dbus.Signal, 20)
	conn.Signal(signals)
	if err := conn.AddMatchSignal(dbus.WithMatchObjectPath(fieldPath)); err != nil {
		t.Fatal(err)
	}
	open := map[string]any{"activateLauncherMenu": func() *dbus.Error {
		for { // what was announced before arrived before
			select {
			case s := <-signals:
				if s.Name == typed { // the bus itself also has something to say
					seen <- s.Name + " " + s.Body[0].(string)
				}
				continue
			default:
			}
			break
		}
		seen <- "open"
		return nil
	}}
	if err := conn.ExportMethodTable(open, shellPath, "org.kde.PlasmaShell"); err != nil {
		t.Fatal(err)
	}
	if _, err := conn.RequestName(shell, dbus.NameFlagDoNotQueue); err != nil {
		t.Fatal(err)
	}
	return seen
}

func startDoor(t *testing.T, conn *dbus.Conn, rest time.Duration) <-chan error {
	t.Helper()
	ctx, stop := context.WithCancel(context.Background())
	t.Cleanup(stop)
	ended := make(chan error, 1)
	go func() { ended <- serve(ctx, conn, rest) }()
	for range 200 {
		var there bool
		if conn.BusObject().Call("org.freedesktop.DBus.NameHasOwner", 0, busName).Store(&there) == nil && there {
			return ended
		}
		time.Sleep(10 * time.Millisecond)
	}
	t.Fatal("the name was not taken")
	return nil
}

func expect(t *testing.T, seen <-chan string, want ...string) {
	t.Helper()
	for _, w := range want {
		select {
		case got := <-seen:
			if got != w {
				t.Fatalf("got %q, want %q", got, w)
			}
		case <-time.After(5 * time.Second):
			t.Fatalf("nothing came, want %q", w)
		}
	}
	select {
	case got := <-seen:
		t.Fatalf("got %q, want nothing more", got)
	default:
	}
}

func TestLeadsToTheField(t *testing.T) {
	connect := startBus(t)
	seen := startShell(t, connect())
	startDoor(t, connect(), time.Minute)
	plasma := connect().Object(busName, object)
	none := map[string]dbus.Variant{"activation-token": dbus.MakeVariant("x")}

	for _, c := range []struct {
		name, method string
		args         []any
		want         []string
	}{
		{"a shortcut", "Activate", []any{none}, []string{"open"}},
		{"typing", "ActivateAction", []any{"Query", []dbus.Variant{dbus.MakeVariant("işık")}, none}, []string{typed + " işık", "open"}},
		{"another action", "ActivateAction", []any{"RunClipboard", []dbus.Variant{}, none}, []string{"open"}},
		{"nothing typed", "ActivateAction", []any{"Query", []dbus.Variant{}, none}, []string{"open"}},
		{"not a text", "ActivateAction", []any{"Query", []dbus.Variant{dbus.MakeVariant(3)}, none}, []string{"open"}},
		{"files", "Open", []any{[]string{"file:///etc/passwd"}, none}, []string{"open"}},
	} {
		if err := plasma.Call(standard+"."+c.method, 0, c.args...).Err; err != nil {
			t.Errorf("%s: %v", c.name, err)
		}
		expect(t, seen, c.want...)
	}
}

func TestWithoutPlasma(t *testing.T) {
	connect := startBus(t)
	startDoor(t, connect(), time.Minute)
	caller := connect()
	for range 2 { // it says so, and is still there
		if err := caller.Object(busName, object).Call(standard+".Activate", dbus.FlagNoAutoStart, map[string]dbus.Variant{}).Err; err == nil {
			t.Fatal("there is no Plasma, and nobody was told")
		}
	}
}

func TestEndsWhenNobodyNeedsIt(t *testing.T) {
	connect := startBus(t)
	ended := startDoor(t, connect(), 100*time.Millisecond)
	select {
	case err := <-ended:
		if err != nil {
			t.Fatal(err)
		}
	case <-time.After(5 * time.Second):
		t.Fatal("it is still there")
	}
	var there bool
	if err := connect().BusObject().Call("org.freedesktop.DBus.NameHasOwner", 0, busName).Store(&there); err != nil || there {
		t.Fatalf("the name is still taken (%v)", err)
	}
}

func TestOnlyOne(t *testing.T) {
	connect := startBus(t)
	startDoor(t, connect(), time.Minute)
	if err := serve(context.Background(), connect(), time.Minute); err == nil {
		t.Fatal("two at the same time")
	}
}

func TestClean(t *testing.T) {
	for in, want := range map[string]string{
		"dolphin":         "dolphin",
		"  iki  kelime ":  "iki  kelime ",
		"a\nb\tc":         "a b c",
		"a\x1b[31mb\x00c": "a[31mbc",
		"":                "",
	} {
		if got := clean(in); got != want {
			t.Errorf("clean(%q) = %q, want %q", in, got, want)
		}
	}
	if got := clean(strings.Repeat("ş", 5000)); len([]rune(got)) != longest {
		t.Errorf("%d characters are too many", len([]rune(got)))
	}
}
