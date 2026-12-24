package shield

import (
	"fmt"
	"net"
	"os"
	"time"
)

const contextManager = "wp_security_context_manager_v1"

// Context opens a socket at path whose clients the window manager holds for sandboxed: it refuses them
// what acts on the whole session, such as pressing keys, the clipboard of others and recording. The
// socket lives until close is called.
func Context(compositor, path, app string) (close func(), err error) {
	conn, err := net.DialUnix("unix", nil, &net.UnixAddr{Name: compositor, Net: "unix"})
	if err != nil {
		return nil, err
	}
	defer conn.Close()
	conn.SetDeadline(time.Now().Add(10 * time.Second))

	// display 1, registry 2, callback 3, manager 4, context 5, callback 6
	if _, err := conn.Write(append(build(1, 1, number(2)), build(1, 0, number(3))...)); err != nil {
		return nil, err
	}
	offer := uint32(0)
	err = until(conn, 3, func(m message) error {
		if m.object() != 2 || m.opcode() != 0 {
			return nil
		}
		if len(m.args()) < 4 {
			return errBroke
		}
		name, _, err := text(m.args()[4:])
		if name == contextManager {
			offer = order.Uint32(m.args())
		}
		return err
	})
	if err != nil {
		return nil, err
	}
	if offer == 0 {
		return nil, fmt.Errorf("the window manager has no %s", contextManager)
	}

	if err := os.Remove(path); err != nil && !os.IsNotExist(err) {
		return nil, err
	}
	listener, err := net.ListenUnix("unix", &net.UnixAddr{Name: path, Net: "unix"})
	if err != nil {
		return nil, err
	}
	// The window manager takes over a copy of it.
	listener.SetUnlinkOnClose(false)
	defer listener.Close()
	socket, err := listener.File()
	if err != nil {
		return nil, err
	}
	defer socket.Close()
	// It listens until our end of this pipe closes.
	theirs, ours, err := os.Pipe()
	if err != nil {
		return nil, err
	}
	defer theirs.Close()
	fail := func(err error) (func(), error) {
		ours.Close()
		os.Remove(path)
		return nil, err
	}
	if _, err := conn.Write(build(2, 0, number(offer), written(contextManager), number(1), number(4))); err != nil {
		return fail(err)
	}
	if err := send(conn, build(4, 1, number(5)), []int{int(socket.Fd()), int(theirs.Fd())}); err != nil {
		return fail(err)
	}
	rest := build(5, 1, written("org.halelinux"))
	rest = append(rest, build(5, 2, written(app))...)
	rest = append(rest, build(5, 4)...)
	rest = append(rest, build(1, 0, number(6))...)
	if _, err := conn.Write(rest); err != nil {
		return fail(err)
	}
	if err := until(conn, 6, func(message) error { return nil }); err != nil {
		return fail(err)
	}
	return func() {
		ours.Close()
		os.Remove(path)
	}, nil
}

// until reads messages until the callback with this number is answered.
func until(conn *net.UnixConn, callback uint32, look func(message) error) error {
	var buf []byte
	data := make([]byte, 16<<10)
	for {
		m, rest, err := cut(buf)
		if err != nil {
			return err
		}
		if m == nil {
			n, err := conn.Read(data)
			if err != nil {
				return err
			}
			buf = append(rest, data[:n]...)
			continue
		}
		buf = rest
		switch {
		case m.object() == callback:
			return nil
		case m.object() == 1 && m.opcode() == 0:
			return fmt.Errorf("the window manager refused: %q", string(m.args()))
		}
		if err := look(m); err != nil {
			return err
		}
	}
}
