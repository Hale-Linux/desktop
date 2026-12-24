// Hale-widgets shows the widgets of a person on the desktop. Their code comes from an assistant or from
// somebody else's design, so nobody trusts it: it runs in a sandbox without home, network, message bus
// and devices, and reaches the window manager through a filter (internal/shield). What a widget wants to
// know or do goes through this program, which looks at every wish.
//
// It runs only while the design has a widget, see systemd/hale-widgets.path.
package main

import (
	"context"
	"errors"
	"fmt"
	"os"
	"os/signal"
	"path/filepath"
	"runtime"
	"strings"
	"syscall"
	"time"
	"unsafe"

	"github.com/godbus/dbus/v5"

	"github.com/Hale-Linux/desktop/internal/shield"
	"github.com/Hale-Linux/desktop/internal/widget"
)

const (
	session     = "org.halelinux.Session1"
	sessionPath = dbus.ObjectPath("/org/halelinux/Session1")
	properties  = "org.freedesktop.DBus.Properties"
	saver       = "org.freedesktop.ScreenSaver"
	linger      = 5 * time.Second // without a widget
)

func note(format string, args ...any) { fmt.Fprintf(os.Stderr, "hale-widgets: "+format+"\n", args...) }

func main() {
	if len(os.Args) > 3 && os.Args[1] == "inside" {
		if err := inside(os.Args[2:]); err != nil {
			note("%v", err)
			os.Exit(1)
		}
		return
	}
	if len(os.Args) == 2 && os.Args[1] == "--enforces" {
		// What haled may let a person allow (CONTRACTS.md of core, chapter 8). Nothing yet.
		fmt.Println(`{"enforces": []}`)
		return
	}
	if len(os.Args) > 1 {
		note("it takes no options")
		os.Exit(64)
	}
	// Sandboxes end with the thread that started them, and only the first thread stays for sure.
	runtime.LockOSThread()
	if err := outside(); err != nil {
		note("%v", err)
		os.Exit(1)
	}
}

func folder(variable, home, otherwise string) string {
	if v := os.Getenv(variable); filepath.IsAbs(v) {
		return v
	}
	return filepath.Join(home, otherwise)
}

func outside() error {
	home, err := os.UserHomeDir()
	if err != nil {
		return err
	}
	runtimeFolder, display := os.Getenv("XDG_RUNTIME_DIR"), os.Getenv("WAYLAND_DISPLAY")
	if runtimeFolder == "" || display == "" {
		return errors.New("there is no Wayland session")
	}
	if !filepath.IsAbs(display) {
		display = filepath.Join(runtimeFolder, display)
	}
	design := filepath.Join(folder("XDG_CONFIG_HOME", home, ".config"), "hale", "look.json")
	store := filepath.Join(folder("XDG_DATA_HOME", home, ".local/share"), "hale", "design", "widgets")
	state := filepath.Join(home, ".local/state/hale")

	look, err := widget.ReadLook(design, store)
	if err != nil {
		return err
	}
	if len(look.Widgets) == 0 {
		return nil
	}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	own := filepath.Join(runtimeFolder, "hale-widgets")
	if err := os.MkdirAll(own, 0o700); err != nil {
		return err
	}
	defer os.RemoveAll(own)
	secured := filepath.Join(own, "context")
	shut, err := shield.Context(display, secured, "org.halelinux.widgets")
	if err != nil {
		return err
	}
	defer shut()

	jobs := make(chan func(), 256)
	post := func(job func()) {
		select {
		case jobs <- job:
		case <-ctx.Done():
		}
	}
	k := &keeper{store: store, book: widget.OpenBook(filepath.Join(state, "widgets.json")), kept: &widget.Kept{Folder: filepath.Join(state, "widget-values")},
		now: time.Now, mood: "night", hits: map[string]int{}, latest: map[string]any{}}
	k.start = func(g *group, limits shield.Limits) (sandbox, error) {
		socket := filepath.Join(own, fmt.Sprintf("group-%d", g.number))
		b, err := open(secured, socket, store, limits, func(s said) { post(func() { k.hear(g, s) }) }, func() {
			os.Remove(socket)
			// At the end of a session everything is told to end at once. That is nobody's fault, so
			// it is not looked for: whoever ended a widget may be about to end this program too.
			select {
			case <-ctx.Done():
			case <-time.After(200 * time.Millisecond):
				post(func() { k.gone(g) })
			}
		})
		if err != nil {
			return nil, err // not a box that is nil
		}
		return b, nil
	}
	bus, err := dbus.ConnectSessionBus()
	if err != nil {
		return fmt.Errorf("no session bus: %w", err)
	}
	defer bus.Close()
	h := newHands(k, bus, func() { post(func() { k.design(k.look) }) })
	k.act = func(g *group, s said) { h.act(g, s, g.box.(*box).filter.Click) }
	feeds := newSources(k, home, post)

	changes := make(chan struct{}, 1)
	if err := watch(filepath.Dir(design), filepath.Base(design), changes); err != nil {
		return err
	}
	signals := make(chan *dbus.Signal, 32)
	bus.Signal(signals)
	if err := errors.Join(
		bus.AddMatchSignal(dbus.WithMatchObjectPath(sessionPath), dbus.WithMatchInterface(properties), dbus.WithMatchSender(session)),
		bus.AddMatchSignal(dbus.WithMatchInterface(saver), dbus.WithMatchMember("ActiveChanged"), dbus.WithMatchSender(saver))); err != nil {
		return err
	}
	k.mood = moodOf(ctx, bus, k.mood)
	k.design(look)
	feeds.changed()

	var empty time.Time
	timer := time.NewTimer(0)
	defer timer.Stop()
	defer func() {
		for _, g := range k.groups {
			g.over = true
			g.box.stop()
			<-g.box.(*box).done
		}
	}()
	for {
		next, err := k.tick()
		if err != nil {
			return err
		}
		if due := feeds.tick(time.Now()); due.Before(next) {
			next = due
		}
		if len(k.look.Widgets) > 0 {
			empty = time.Time{}
		} else if empty.IsZero() {
			empty = time.Now().Add(linger)
		} else if time.Now().After(empty) {
			return nil
		}
		if !empty.IsZero() && empty.Before(next) {
			next = empty
		}
		timer.Reset(max(10*time.Millisecond, time.Until(next)))
		select {
		case <-ctx.Done():
			return nil
		case <-timer.C:
		case job := <-jobs:
			job()
		case <-changes:
			fresh, err := widget.ReadLook(design, store)
			if err != nil {
				note("the design cannot be read, the old one stays: %v", err)
				continue
			}
			if string(fresh.Raw) != string(k.look.Raw) {
				k.changeLook(fresh.Raw)
			}
			k.design(fresh)
			feeds.changed()
		case s, ok := <-signals:
			if !ok {
				return errors.New("the session bus is gone")
			}
			if strings.HasSuffix(s.Name, ".ActiveChanged") {
				if on, fits := first[bool](s.Body); fits && on != feeds.asleep {
					feeds.asleep = on
					feeds.changed()
				}
			} else if s.Path == sessionPath {
				k.changeMood(moodOf(ctx, bus, k.mood))
			}
		}
	}
}

func first[T any](body []any) (T, bool) {
	var none T
	if len(body) == 0 {
		return none, false
	}
	v, ok := body[0].(T)
	return v, ok
}

func moodOf(ctx context.Context, bus *dbus.Conn, otherwise string) string {
	ctx, cancel := context.WithTimeout(ctx, 2*time.Second)
	defer cancel()
	v := dbus.Variant{}
	if bus.Object(session, sessionPath).CallWithContext(ctx, properties+".Get", 0, session, "Mood").Store(&v) != nil {
		return otherwise
	}
	if mood, _ := v.Value().(string); mood == "night" || mood == "day" {
		return mood
	}
	return otherwise
}

// watch tells when a file in a folder was written or replaced. The kernel tells by itself, nothing is asked.
func watch(folder, name string, changes chan<- struct{}) error {
	fd, err := syscall.InotifyInit1(syscall.IN_CLOEXEC | syscall.IN_NONBLOCK)
	if err != nil {
		return err
	}
	file := os.NewFile(uintptr(fd), "inotify")
	if _, err := syscall.InotifyAddWatch(fd, folder, syscall.IN_CLOSE_WRITE|syscall.IN_MOVED_TO|syscall.IN_DELETE|syscall.IN_MOVED_FROM); err != nil {
		file.Close()
		return fmt.Errorf("cannot watch %s: %w", folder, err)
	}
	go func() {
		defer file.Close()
		buf := make([]byte, 16<<10)
		for {
			n, err := file.Read(buf)
			if err != nil {
				return
			}
			for at := 0; at+syscall.SizeofInotifyEvent <= n; {
				event := (*syscall.InotifyEvent)(unsafe.Pointer(&buf[at]))
				at += syscall.SizeofInotifyEvent
				if strings.TrimRight(string(buf[at:at+int(event.Len)]), "\x00") == name {
					select {
					case changes <- struct{}{}:
					default:
					}
				}
				at += int(event.Len)
			}
		}
	}()
	return nil
}
