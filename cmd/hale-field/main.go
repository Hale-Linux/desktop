// Hale-field leads to the command field whatever Plasma sends to its own search window, KRunner:
// Alt+Space, Alt+F2, the search key of a keyboard, and typing on the empty desktop. The last only
// under another wallpaper than Hale's own, which hands the letters to the field without a detour.
//
// Plasma has one way to reach KRunner: it activates org.kde.krunner on the session bus. The unit
// behind that name starts this program instead (systemd/plasma-krunner.service.d). It tells the field
// what was typed, asks Plasma to open its launcher, and ends when nobody needs it for a while.
//
// With --mend it looks once, after login, whether the parts everybody needs are on the strip.
package main

import (
	"context"
	"errors"
	"fmt"
	"os"
	"os/signal"
	"strings"
	"sync"
	"syscall"
	"time"
	"unicode"

	"github.com/godbus/dbus/v5"
)

const (
	busName  = "org.kde.krunner"
	object   = dbus.ObjectPath("/org/kde/krunner")
	standard = "org.freedesktop.Application"

	shell     = "org.kde.plasmashell"
	shellPath = dbus.ObjectPath("/PlasmaShell")
	openField = "org.kde.PlasmaShell.activateLauncherMenu"

	// The field listens for this signal. It is always followed by the activation.
	fieldPath = dbus.ObjectPath("/org/halelinux/Field")
	typed     = "org.halelinux.Field1.Typed"

	longest  = 2000 // characters
	patience = 5 * time.Second
	linger   = time.Minute
)

// door stands where KRunner used to be.
type door struct {
	conn *dbus.Conn
	used chan struct{}
	// one after the other, so that a text and its activation stay together
	mu sync.Mutex
}

// Activate comes from the keyboard shortcuts.
func (d *door) Activate(map[string]dbus.Variant) *dbus.Error {
	return d.open("")
}

// Open belongs to the interface. KRunner opens no files, and neither does this.
func (d *door) Open([]string, map[string]dbus.Variant) *dbus.Error {
	return d.open("")
}

// ActivateAction with the action Query and a text is somebody typing on the empty desktop. It comes
// again with every letter until the field has the keyboard, each time with the whole text.
func (d *door) ActivateAction(action string, parameters []dbus.Variant, _ map[string]dbus.Variant) *dbus.Error {
	text := ""
	if action == "Query" && len(parameters) > 0 {
		text, _ = parameters[0].Value().(string)
	}
	return d.open(clean(text))
}

func (d *door) open(text string) *dbus.Error {
	d.mu.Lock()
	defer d.mu.Unlock()
	select {
	case d.used <- struct{}{}:
	default:
	}
	if text != "" {
		if err := d.conn.Emit(fieldPath, typed, text); err != nil {
			return dbus.MakeFailedError(err)
		}
	}
	ctx, cancel := context.WithTimeout(context.Background(), patience)
	defer cancel()
	if err := d.conn.Object(shell, shellPath).CallWithContext(ctx, openField, dbus.FlagNoAutoStart).Err; err != nil {
		return dbus.MakeFailedError(fmt.Errorf("cannot open the field: %w", err))
	}
	return nil
}

// clean keeps what can stand in a line of text.
func clean(text string) string {
	text = strings.Map(func(r rune) rune {
		switch {
		case unicode.IsSpace(r):
			return ' '
		case !unicode.IsPrint(r):
			return -1
		}
		return r
	}, text)
	if runes := []rune(text); len(runes) > longest {
		text = string(runes[:longest])
	}
	return strings.TrimLeft(text, " ")
}

// serve answers until nobody asked for as long as rest, or until ctx ends.
func serve(ctx context.Context, conn *dbus.Conn, rest time.Duration) error {
	d := &door{conn: conn, used: make(chan struct{}, 1)}
	if err := conn.Export(d, object, standard); err != nil {
		return err
	}
	reply, err := conn.RequestName(busName, dbus.NameFlagDoNotQueue)
	if err != nil {
		return err
	}
	if reply != dbus.RequestNameReplyPrimaryOwner {
		return errors.New(busName + " is already there")
	}
	idle := time.NewTimer(rest)
	defer idle.Stop()
	for {
		select {
		case <-d.used:
			idle.Reset(rest)
			continue
		case <-conn.Context().Done():
			return errors.New("the session bus is gone")
		case <-ctx.Done():
		case <-idle.C:
		}
		break
	}
	// Whoever asks from now on starts a new one; what has already arrived is still answered.
	if _, err := conn.ReleaseName(busName); err != nil {
		return err
	}
	time.Sleep(min(rest, 200*time.Millisecond))
	d.mu.Lock()
	defer d.mu.Unlock()
	return nil
}

func run() error {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	conn, err := dbus.ConnectSessionBus()
	if err != nil {
		return fmt.Errorf("no session bus: %w", err)
	}
	defer conn.Close()
	return serve(ctx, conn, linger)
}

func main() {
	do := run
	if len(os.Args) == 2 && os.Args[1] == "--mend" {
		do = runMend
	}
	if err := do(); err != nil {
		fmt.Fprintln(os.Stderr, "hale-field:", err)
		os.Exit(1)
	}
}
