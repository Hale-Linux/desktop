package shield

import (
	"fmt"
	"sync"
	"time"
)

// What a program that draws needs. Everything else is not even shown to it.
var needed = map[string]bool{
	"wl_compositor": true, "wl_shm": true, "wl_seat": true, "wl_output": true, "zwlr_layer_shell_v1": true,
	"wp_viewporter": true, "wp_fractional_scale_manager_v1": true, "wp_cursor_shape_manager_v1": true,
	"zxdg_output_manager_v1": true, "kde_output_order_v1": true, "wp_presentation": true,
}

// Layers of zwlr_layer_shell_v1.
const (
	layerBottom = 1 // above the wallpaper, below all windows
	layerTop    = 2 // above the windows, below sheets, approval and lock
)

// Limits is what one program may ask for.
type Limits struct {
	Surfaces      int // at the same time
	Above         bool
	Width, Height uint32 // of a surface below the windows; above them never more than MostWidth x MostHeight
}

// The largest surface that can lie above the windows of a person.
const (
	MostWidth  = 900
	MostHeight = 700
)

type kind uint8

const (
	registry kind = iota + 1
	seat
	pointer
	touch
	shell
	surface
)

// rules follows one connection: it knows which numbers of it are what, and decides about each message.
type rules struct {
	limits Limits
	press  func(time.Time) // a real button or finger of the person
	say    func(string)

	mu      sync.Mutex
	known   map[uint32]kind
	offered map[uint32]string // interfaces by their number in the registry
	layer   map[uint32]uint32 // of each surface
	count   int
}

func newRules(limits Limits, press func(time.Time), say func(string)) *rules {
	return &rules{limits: limits, press: press, say: say, known: map[uint32]kind{}, offered: map[uint32]string{}, layer: map[uint32]uint32{}}
}

// up looks at what the program sends, and corrects it in place. An error ends the connection.
func (r *rules) up(m message) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	args := m.args()
	need := func(n int) error {
		if len(args) < n {
			return errBroke
		}
		return nil
	}
	if m.object() == 1 { // the display
		if m.opcode() == 1 {
			if err := need(4); err != nil {
				return err
			}
			r.known[order.Uint32(args)] = registry
		}
		return nil
	}
	switch r.known[m.object()] {
	case registry:
		return r.bind(args)
	case seat: // get_pointer, get_keyboard, get_touch
		if m.opcode() == 0 || m.opcode() == 2 {
			if err := need(4); err != nil {
				return err
			}
			r.known[order.Uint32(args)] = map[uint32]kind{0: pointer, 2: touch}[m.opcode()]
		}
	case shell:
		if m.opcode() == 0 {
			return r.surface(args)
		}
	case surface:
		return r.change(m)
	}
	return nil
}

func (r *rules) bind(args []byte) error {
	if len(args) < 4 {
		return errBroke
	}
	name, size, err := text(args[4:])
	if err != nil {
		return err
	}
	if len(args) != 4+size+8 {
		return errBroke
	}
	if offered := r.offered[order.Uint32(args)]; offered != name || !needed[name] {
		return fmt.Errorf("asked for %q, which was not offered", name)
	}
	id := order.Uint32(args[len(args)-4:])
	switch name {
	case "wl_seat":
		r.known[id] = seat
	case "zwlr_layer_shell_v1":
		r.known[id] = shell
	}
	return nil
}

// surface is get_layer_surface: new object, surface, screen, layer, name.
func (r *rules) surface(args []byte) error {
	if len(args) < 16 {
		return errBroke
	}
	if r.count >= r.limits.Surfaces {
		return fmt.Errorf("more than %d surfaces", r.limits.Surfaces)
	}
	r.count++
	id := order.Uint32(args)
	r.known[id] = surface
	r.layer[id] = r.lowered(args[12:])
	return nil
}

// lowered puts a layer that is not allowed back to the one below the windows.
func (r *rules) lowered(arg []byte) uint32 {
	layer := order.Uint32(arg)
	if layer <= layerBottom || layer == layerTop && r.limits.Above {
		return layer
	}
	r.say(fmt.Sprintf("layer %d was refused", layer))
	order.PutUint32(arg, layerBottom)
	return layerBottom
}

func (r *rules) change(m message) error {
	args, id := m.args(), m.object()
	switch op := m.opcode(); op {
	case 0: // set_size
		if len(args) < 8 {
			return errBroke
		}
		width, height := r.limits.Width, r.limits.Height
		if r.layer[id] == layerTop {
			width, height = min(width, MostWidth), min(height, MostHeight)
		}
		for i, most := range []uint32{width, height} {
			// 0 lets the window manager choose, and it would take the whole screen
			if v := order.Uint32(args[i*4:]); v == 0 || v > most {
				r.say(fmt.Sprintf("size %d was cut to %d", v, most))
				order.PutUint32(args[i*4:], most)
			}
		}
	case 2: // set_exclusive_zone: 0 or -1, never room that windows have to leave
		if len(args) < 4 {
			return errBroke
		}
		if int32(order.Uint32(args)) > 0 {
			r.say("room was refused")
			order.PutUint32(args, 0)
		}
	case 4: // set_keyboard_interactivity
		if len(args) < 4 {
			return errBroke
		}
		if order.Uint32(args) != 0 {
			r.say("the keyboard was refused")
			order.PutUint32(args, 0)
		}
	case 7: // destroy
		delete(r.known, id)
		delete(r.layer, id)
		r.count--
	case 8: // set_layer
		if len(args) < 4 {
			return errBroke
		}
		layer := r.lowered(args)
		if layer == layerTop && r.layer[id] != layerTop {
			// its size was allowed for below the windows; nothing honest changes this later
			return fmt.Errorf("moved a surface above the windows")
		}
		r.layer[id] = layer
	}
	return nil
}

// down looks at what the window manager sends; false leaves the message out.
func (r *rules) down(m message) (bool, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	args := m.args()
	if m.object() == 1 {
		if m.opcode() == 1 && len(args) >= 4 { // delete_id: the number can be given out again
			delete(r.known, order.Uint32(args))
		}
		return true, nil
	}
	switch r.known[m.object()] {
	case registry:
		if m.opcode() != 0 {
			return true, nil
		}
		if len(args) < 4 {
			return false, errBroke
		}
		name, _, err := text(args[4:])
		if err != nil {
			return false, err
		}
		r.offered[order.Uint32(args)] = name
		return needed[name], nil
	case pointer: // button, pressed or released
		if m.opcode() == 3 {
			r.press(time.Now())
		}
	case touch: // down or up
		if m.opcode() <= 1 {
			r.press(time.Now())
		}
	}
	return true, nil
}
