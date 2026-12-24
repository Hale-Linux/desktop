package shield

import (
	"net"
	"os"
	"sync"
	"syscall"
	"time"
)

// Filter lets programs in at one socket and speaks for them at another.
type Filter struct {
	listener *net.UnixListener
	target   string
	limits   Limits
	say      func(string)

	mu     sync.Mutex
	click  time.Time
	closed bool
	open   map[*net.UnixConn]bool
	told   map[string]bool
	ended  string
}

// Listen opens the socket at path for programs that then reach the one at target. say is told what
// was refused.
func Listen(path, target string, limits Limits, say func(string)) (*Filter, error) {
	if err := os.Remove(path); err != nil && !os.IsNotExist(err) {
		return nil, err
	}
	listener, err := net.ListenUnix("unix", &net.UnixAddr{Name: path, Net: "unix"})
	if err != nil {
		return nil, err
	}
	f := &Filter{listener: listener, target: target, limits: limits, say: say, open: map[*net.UnixConn]bool{}, told: map[string]bool{}}
	go f.serve()
	return f, nil
}

func (f *Filter) serve() {
	for {
		program, err := f.listener.AcceptUnix()
		if err != nil {
			return
		}
		manager, err := net.DialUnix("unix", nil, &net.UnixAddr{Name: f.target, Net: "unix"})
		if err != nil {
			f.say("no window manager: " + err.Error())
			program.Close()
			continue
		}
		if !f.keep(program, manager) {
			return
		}
		r := newRules(f.limits, f.pressed, f.once)
		go f.pump(program, manager, func(m message) (bool, error) { return true, r.up(m) })
		go f.pump(manager, program, r.down)
	}
}

func (f *Filter) keep(conns ...*net.UnixConn) bool {
	f.mu.Lock()
	defer f.mu.Unlock()
	for _, c := range conns {
		if f.closed {
			c.Close()
			continue
		}
		f.open[c] = true
	}
	return !f.closed
}

func (f *Filter) pressed(at time.Time) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.click = at
}

// once tells each refusal a single time: a program that asks again and again does not fill the log.
func (f *Filter) once(text string) {
	f.mu.Lock()
	known := f.told[text] || len(f.told) >= 20
	if !known {
		f.told[text] = true
	}
	f.mu.Unlock()
	if !known {
		f.say(text)
	}
}

func (f *Filter) end(err error) {
	f.mu.Lock()
	f.ended = err.Error()
	f.mu.Unlock()
	f.say("the connection was ended: " + err.Error())
}

// Ended says why the filter itself ended a connection, "" when it did not.
func (f *Filter) Ended() string {
	f.mu.Lock()
	defer f.mu.Unlock()
	return f.ended
}

// Click says whether the person pressed or let go something of this program within the given time. Each
// press counts once: a program cannot do more than the person asked for.
func (f *Filter) Click(within time.Duration) bool {
	f.mu.Lock()
	defer f.mu.Unlock()
	fresh := time.Since(f.click) <= within
	f.click = time.Time{}
	return fresh
}

// Close ends every connection.
func (f *Filter) Close() {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.closed = true
	f.listener.Close()
	for c := range f.open {
		c.Close()
	}
	f.open = nil
}

func (f *Filter) drop(conns ...*net.UnixConn) {
	f.mu.Lock()
	defer f.mu.Unlock()
	for _, c := range conns {
		c.Close()
		delete(f.open, c)
	}
}

// pump carries messages and the files that belong to them from one side to the other.
func (f *Filter) pump(from, to *net.UnixConn, look func(message) (bool, error)) {
	defer f.drop(from, to)
	var rest []byte
	var files []int // that wait for the message they belong to
	defer func() { shut(files) }()
	data, control := make([]byte, 64<<10), make([]byte, 4<<10)
	for {
		n, cn, flags, _, err := from.ReadMsgUnix(data, control)
		files = append(files, received(control[:cn])...)
		if err != nil || n == 0 || flags&syscall.MSG_CTRUNC != 0 || len(files) > 64 {
			return
		}
		rest = append(rest, data[:n]...)
		var out []byte
		for {
			m, left, err := cut(rest)
			pass := m != nil
			if m != nil {
				pass, err = look(m)
			}
			if err != nil {
				f.end(err)
				return
			}
			if m == nil {
				break
			}
			if pass {
				out = append(out, m...)
			}
			rest = left
		}
		if len(out) == 0 {
			continue
		}
		if err := send(to, out, files); err != nil {
			return
		}
		shut(files)
		files = nil
	}
}

func send(to *net.UnixConn, out []byte, files []int) error {
	var control []byte
	if len(files) > 0 {
		control = syscall.UnixRights(files...)
	}
	for len(out) > 0 {
		n, _, err := to.WriteMsgUnix(out, control, nil)
		if err != nil {
			return err
		}
		out, control = out[n:], nil
	}
	return nil
}

func received(control []byte) []int {
	var files []int
	if len(control) == 0 {
		return nil
	}
	parts, err := syscall.ParseSocketControlMessage(control)
	if err != nil {
		return nil
	}
	for _, part := range parts {
		if some, err := syscall.ParseUnixRights(&part); err == nil {
			files = append(files, some...)
		}
	}
	return files
}

func shut(files []int) {
	for _, file := range files {
		syscall.Close(file)
	}
}
