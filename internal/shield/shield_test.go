package shield

import (
	"net"
	"os"
	"path/filepath"
	"strings"
	"syscall"
	"testing"
	"time"
)

func value(v uint32) []byte { return number(v) }

func rulesFor(limits Limits) (*rules, *[]string, *int) {
	said, presses := &[]string{}, new(int)
	r := newRules(limits, func(time.Time) { *presses++ }, func(s string) { *said = append(*said, s) })
	return r, said, presses
}

func up(t *testing.T, r *rules, m []byte) error {
	t.Helper()
	whole, rest, err := cut(m)
	if err != nil || whole == nil || len(rest) != 0 {
		t.Fatalf("the test built a broken message: %v", err)
	}
	return r.up(whole)
}

func offer(t *testing.T, r *rules, at uint32, name string) bool {
	t.Helper()
	pass, err := r.down(message(build(2, 0, value(at), written(name), value(1))))
	if err != nil {
		t.Fatal(err)
	}
	return pass
}

// layered gives rules with a bound shell as object 10 and a surface as object 20.
func layered(t *testing.T, limits Limits, layer uint32) (*rules, *[]string) {
	r, said, _ := rulesFor(limits)
	up(t, r, build(1, 1, value(2)))
	offer(t, r, 7, "zwlr_layer_shell_v1")
	if err := up(t, r, build(2, 0, value(7), written("zwlr_layer_shell_v1"), value(4), value(10))); err != nil {
		t.Fatal(err)
	}
	m := build(10, 0, value(20), value(5), value(0), value(layer), written("hale-widget"))
	if err := up(t, r, m); err != nil {
		t.Fatal(err)
	}
	return r, said
}

func TestOnlyWhatDrawingNeedsIsOffered(t *testing.T) {
	r, _, _ := rulesFor(Limits{Surfaces: 1})
	up(t, r, build(1, 1, value(2)))
	for name, want := range map[string]bool{
		"wl_compositor": true, "wl_shm": true, "zwlr_layer_shell_v1": true, "wl_data_device_manager": false, "xdg_wm_base": false,
		"zwp_primary_selection_device_manager_v1": false, "org_kde_kwin_fake_input": false, "zkde_screencast_unstable_v1": false,
		"wl_subcompositor": false, "zwp_text_input_manager_v3": false, "something_new_v1": false, "kde_output_management_v2": false,
	} {
		if got := offer(t, r, 3, name); got != want {
			t.Errorf("%s: offered %v, want %v", name, got, want)
		}
		err := up(t, r, build(2, 0, value(3), written(name), value(1), value(9)))
		if (err == nil) != want {
			t.Errorf("%s: asked for all the same, the answer was %v", name, err)
		}
	}
	offer(t, r, 5, "wl_shm")
	if up(t, r, build(2, 0, value(5), written("xdg_wm_base"), value(1), value(9))) == nil {
		t.Error("a number was used under another name")
	}
}

func TestLayersAreHeldBack(t *testing.T) {
	limits := Limits{Surfaces: 2, Width: 900, Height: 700}
	m := message(build(10, 0, value(20), value(5), value(0), value(3), written("x")))
	r, _ := layered(t, limits, 1)
	delete(r.known, 20)
	if err := r.up(m); err != nil || order.Uint32(m.args()[12:]) != layerBottom {
		t.Errorf("the overlay became layer %d, %v", order.Uint32(m.args()[12:]), err)
	}
	if up(t, r, build(10, 0, value(21), value(6), value(0), value(1), written("x"))) == nil {
		t.Error("a third surface was allowed")
	}
	if err := up(t, r, build(20, 7)); err != nil {
		t.Fatal(err)
	}
	if err := up(t, r, build(10, 0, value(21), value(6), value(0), value(1), written("x"))); err != nil {
		t.Errorf("one is gone, but the next was refused: %v", err)
	}

	for _, one := range []struct {
		name          string
		op            uint32
		in, want      []uint32
		above, larger bool
	}{
		{name: "size", op: 0, in: []uint32{1600, 100}, want: []uint32{900, 100}},
		{name: "size left to the window manager", op: 0, in: []uint32{0, 0}, want: []uint32{900, 700}},
		{name: "large below the windows", op: 0, in: []uint32{3000, 1500}, want: []uint32{2560, 1440}, larger: true},
		{name: "large above them", op: 0, in: []uint32{3000, 1500}, want: []uint32{900, 700}, larger: true, above: true},
		{name: "room", op: 2, in: []uint32{400}, want: []uint32{0}},
		{name: "no room, the whole screen", op: 2, in: []uint32{0xffffffff}, want: []uint32{0xffffffff}},
		{name: "keyboard", op: 4, in: []uint32{1}, want: []uint32{0}},
		{name: "keyboard on demand", op: 4, in: []uint32{2}, want: []uint32{0}},
		{name: "overlay later", op: 8, in: []uint32{3}, want: []uint32{1}},
	} {
		limits, layer := limits, uint32(layerBottom)
		if one.larger {
			limits.Width, limits.Height = 2560, 1440
		}
		if one.above {
			limits.Above, layer = true, layerTop
		}
		r, _ := layered(t, limits, layer)
		var parts [][]byte
		for _, v := range one.in {
			parts = append(parts, value(v))
		}
		m := message(build(20, one.op, parts...))
		if err := r.up(m); err != nil {
			t.Errorf("%s: %v", one.name, err)
		}
		for i, want := range one.want {
			if got := order.Uint32(m.args()[i*4:]); got != want {
				t.Errorf("%s: %d became %d, want %d", one.name, one.in[i], got, want)
			}
		}
	}
	r, _ = layered(t, Limits{Surfaces: 1, Above: true, Width: 2560, Height: 1440}, 1)
	if up(t, r, build(20, 8, value(2))) == nil {
		t.Error("a large surface was lifted above the windows")
	}
}

func TestOnlyRealPressesCount(t *testing.T) {
	r, _, presses := rulesFor(Limits{Surfaces: 1})
	up(t, r, build(1, 1, value(2)))
	offer(t, r, 4, "wl_seat")
	up(t, r, build(2, 0, value(4), written("wl_seat"), value(5), value(11)))
	up(t, r, build(11, 0, value(12))) // pointer
	up(t, r, build(11, 1, value(13))) // keyboard
	r.down(message(build(12, 2, value(0), value(0), value(0))))
	r.down(message(build(13, 3, value(0), value(0), value(0), value(1))))
	if *presses != 0 {
		t.Errorf("a movement or a key counted as a press")
	}
	r.down(message(build(12, 3, value(0), value(0), value(272), value(1))))
	if *presses != 1 {
		t.Errorf("a press did not count")
	}
	r.down(message(build(1, 1, value(12))))
	r.down(message(build(12, 3, value(0), value(0), value(272), value(1))))
	if *presses != 1 {
		t.Errorf("an object that is gone still counts")
	}
}

func TestBrokenMessagesEndTheConnection(t *testing.T) {
	for _, m := range [][]byte{
		append(value(1), value(4<<16)...),                                 // shorter than its head
		append(value(1), value(9<<16)...),                                 // not a step of 4
		build(2, 0, value(7)),                                             // bind without a name
		build(2, 0, value(7), value(1<<30)),                               // a text longer than the message
		build(2, 0, value(7), written("wl_shm"), value(1)),                // without the new object
		build(10, 0, value(20)), build(20, 0), build(20, 4), build(20, 8), // too few arguments
	} {
		r, _ := layered(t, Limits{Surfaces: 5}, 1)
		whole, _, err := cut(m)
		if err == nil && whole != nil {
			err = r.up(whole)
		}
		if err == nil {
			t.Errorf("% x was let through", m)
		}
	}
	if m, rest, err := cut(build(1, 0, value(3))[:10]); m != nil || err != nil || len(rest) != 10 {
		t.Error("half a message has to wait for the rest")
	}
}

// TestFilterCarriesFiles plays both ends: a file travels with its message, also when that is torn in two.
func TestFilterCarriesFiles(t *testing.T) {
	folder := t.TempDir()
	manager, err := net.ListenUnix("unix", &net.UnixAddr{Name: filepath.Join(folder, "manager"), Net: "unix"})
	if err != nil {
		t.Fatal(err)
	}
	defer manager.Close()
	said := make(chan string, 9)
	f, err := Listen(filepath.Join(folder, "door"), filepath.Join(folder, "manager"), Limits{Surfaces: 1}, func(s string) { said <- s })
	if err != nil {
		t.Fatal(err)
	}
	defer f.Close()
	program, err := net.DialUnix("unix", nil, &net.UnixAddr{Name: filepath.Join(folder, "door"), Net: "unix"})
	if err != nil {
		t.Fatal(err)
	}
	defer program.Close()
	far, err := manager.AcceptUnix()
	if err != nil {
		t.Fatal(err)
	}
	defer far.Close()
	far.SetDeadline(time.Now().Add(5 * time.Second))

	file, err := os.CreateTemp(folder, "")
	if err != nil {
		t.Fatal(err)
	}
	defer file.Close()
	m := build(30, 0, value(1), value(2))
	if _, _, err := program.WriteMsgUnix(m[:6], syscall.UnixRights(int(file.Fd())), nil); err != nil {
		t.Fatal(err)
	}
	time.Sleep(20 * time.Millisecond)
	program.Write(m[6:])
	data, control := make([]byte, 100), make([]byte, 100)
	n, cn, _, _, err := far.ReadMsgUnix(data, control)
	if err != nil || string(data[:n]) != string(m) {
		t.Fatalf("% x arrived, %v", data[:n], err)
	}
	files := received(control[:cn])
	defer shut(files)
	if len(files) != 1 {
		t.Fatalf("%d files arrived", len(files))
	}

	if f.Click(time.Minute) {
		t.Error("nobody pressed anything")
	}
	f.pressed(time.Now())
	if !f.Click(time.Minute) || f.Click(time.Minute) {
		t.Error("a press counts once")
	}
	program.Write(append(value(1), value(4<<16)...))
	if n, err := far.Read(data); err == nil {
		t.Errorf("%d bytes came after a broken message", n)
	}
	if s := <-said; !strings.Contains(s, "broken") || f.Ended() == "" {
		t.Errorf("the reason was %q", s)
	}
}
