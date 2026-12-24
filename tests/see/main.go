// Command see tells what a screen reader finds in the desktop of a test session.
//
//	see tree [PROGRAM]     everything, one line each: role | name | description | x,y,width,height | states
//	see at NAME [ROLE]     the middle of the thing with this name, for hands; NAME can end in *
//	see text NAME [ROLE]   its description
//	see is NAME [ROLE]     only the exit status
//	see contrast PICTURE X Y WIDTH HEIGHT    between the lightest and the darkest point there
package main

import (
	"errors"
	"fmt"
	"os"
	"strings"
	"time"

	"github.com/godbus/dbus/v5"
)

const (
	accessible = "org.a11y.atspi.Accessible"
	component  = "org.a11y.atspi.Component"
	root       = dbus.ObjectPath("/org/a11y/atspi/accessible/root")
)

// Numbers of AtspiStateType.
var states = []struct {
	bit  uint
	name string
}{{4, "checked"}, {7, "editable"}, {8, "enabled"}, {10, "expanded"}, {12, "focused"}, {23, "selected"}}

const showing = 25

type reference struct {
	Bus  string
	Path dbus.ObjectPath
}

type thing struct {
	at                      reference
	depth                   int
	role, name, description string
	x, y, width, height     int32
	states                  []string
	shown                   bool
}

type reader struct{ conn *dbus.Conn }

func open() (*reader, error) {
	session, err := dbus.ConnectSessionBus()
	if err != nil {
		return nil, err
	}
	defer session.Close()
	var address string
	if err := session.Object("org.a11y.Bus", "/org/a11y/bus").Call("org.a11y.Bus.GetAddress", 0).Store(&address); err != nil {
		return nil, fmt.Errorf("no accessibility bus: %w", err)
	}
	conn, err := dbus.Connect(address)
	if err != nil {
		return nil, err
	}
	return &reader{conn}, nil
}

func (r *reader) text(at reference, property string) string {
	v, err := r.conn.Object(at.Bus, at.Path).GetProperty(accessible + "." + property)
	if err != nil {
		return ""
	}
	s, _ := v.Value().(string)
	return strings.Join(strings.Fields(s), " ")
}

func (r *reader) children(at reference) (found []reference) {
	_ = r.conn.Object(at.Bus, at.Path).Call(accessible+".GetChildren", 0).Store(&found)
	return found
}

// look reads one thing. What goes away meanwhile stays empty.
func (r *reader) look(at reference, depth int) thing {
	t := thing{at: at, depth: depth, name: r.text(at, "Name"), description: r.text(at, "Description")}
	o := r.conn.Object(at.Bus, at.Path)
	_ = o.Call(accessible+".GetRoleName", 0).Store(&t.role)
	t.role = strings.TrimPrefix(t.role, "push ") // older versions say "push button"
	var box struct{ X, Y, W, H int32 }
	if o.Call(component+".GetExtents", 0, uint32(0)).Store(&box) == nil {
		t.x, t.y, t.width, t.height = box.X, box.Y, box.W, box.H
	}
	var bits []uint32
	if o.Call(accessible+".GetState", 0).Store(&bits) == nil && len(bits) == 2 {
		all := uint64(bits[1])<<32 | uint64(bits[0])
		for _, s := range states {
			if all&(1<<s.bit) != 0 && s.name != "enabled" {
				t.states = append(t.states, s.name)
			}
		}
		t.shown = all&(1<<showing) != 0
	}
	return t
}

// walk visits a program from its windows inwards until visit says that it is enough.
func (r *reader) walk(program string, visit func(thing) bool) error {
	var programs []reference
	if err := r.conn.Object("org.a11y.atspi.Registry", root).Call(accessible+".GetChildren", 0).Store(&programs); err != nil {
		return err
	}
	var down func(at reference, depth int) bool
	down = func(at reference, depth int) bool {
		if depth > 60 {
			return true
		}
		if !visit(r.look(at, depth)) {
			return false
		}
		for _, child := range r.children(at) {
			if !down(child, depth+1) {
				return false
			}
		}
		return true
	}
	for _, p := range programs {
		if r.text(p, "Name") == program && !down(p, 0) {
			return nil
		}
	}
	return nil
}

func (r *reader) find(name, role string) (found *thing, err error) {
	start, open := strings.CutSuffix(name, "*")
	err = r.walk("plasmashell", func(t thing) bool {
		if t.shown && t.width > 0 && t.height > 0 && (role == "" || t.role == role) && (t.name == name || open && strings.HasPrefix(t.name, start)) {
			found = &t
			return false
		}
		return true
	})
	if err == nil && found == nil {
		err = fmt.Errorf("there is no %q", name)
	}
	return found, err
}

func run(args []string) error {
	if args[0] == "contrast" {
		return contrast(args[1:])
	}
	time.AfterFunc(20*time.Second, func() { fmt.Fprintln(os.Stderr, "see: no answer"); os.Exit(1) })
	r, err := open()
	if err != nil {
		return err
	}
	defer r.conn.Close()
	switch {
	case args[0] == "tree":
		program := "plasmashell"
		if len(args) > 1 {
			program = args[1]
		}
		return r.walk(program, func(t thing) bool {
			if !t.shown {
				t.states = append(t.states, "hidden")
			}
			fmt.Printf("%s%s | %s | %s | %d,%d,%d,%d | %s\n", strings.Repeat("  ", t.depth), t.role, t.name, t.description,
				t.x, t.y, t.width, t.height, strings.Join(t.states, " "))
			return true
		})
	case len(args) < 2:
		return errors.New("which one?")
	}
	role := ""
	if len(args) > 2 {
		role = args[2]
	}
	t, err := r.find(args[1], role)
	if err != nil {
		return err
	}
	switch args[0] {
	case "at":
		fmt.Println(t.x+t.width/2, t.y+t.height/2)
	case "value":
		// what stands in a line that one writes on
		var written string
		if err := r.conn.Object(t.at.Bus, t.at.Path).Call("org.a11y.atspi.Text.GetText", 0, int32(0), int32(-1)).Store(&written); err != nil {
			return err
		}
		fmt.Println(written)
	case "text":
		fmt.Println(t.description)
	case "is":
	default:
		return fmt.Errorf("unknown command %q", args[0])
	}
	return nil
}

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: see {tree [PROGRAM] | at NAME [ROLE] | text NAME [ROLE] | value NAME [ROLE] | is NAME [ROLE] | contrast PICTURE X Y WIDTH HEIGHT}")
		os.Exit(64)
	}
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, "see:", err)
		os.Exit(1)
	}
}
