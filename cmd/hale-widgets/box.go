package main

import (
	"bufio"
	"encoding/json"
	"errors"
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"syscall"

	"github.com/Hale-Linux/desktop/internal/shield"
)

const (
	widgetsInside = "/widgets"
	frameFolder   = "/usr/share/hale/widgets/frame"
	bubblewrap    = "/usr/bin/bwrap"
)

// Where Qt keeps its modules.
var qmlFolders = []string{"/usr/lib64/qt6/qml", "/usr/lib/qt6/qml"}

// The program of Qt that shows a QML file. The image has it under the first name.
var players = []string{"/usr/libexec/hale-qml", "/usr/bin/qml-qt6", "/usr/bin/qml6"}

func player() (string, error) {
	for _, path := range players {
		if info, err := os.Stat(path); err == nil && info.Mode()&0o111 != 0 {
			return path, nil
		}
	}
	return "", errors.New("the program that shows QML is missing")
}

// box is one sandbox with some widgets in it.
type box struct {
	filter  *shield.Filter
	conn    *net.UnixConn
	command *exec.Cmd
	out     chan []byte
	done    chan struct{}
}

// arguments of bubblewrap: the system read-only, the sources of the widgets, one socket to the window manager.
// No home, no network, no message bus, no devices, and no way to more rights.
func arguments(self, qml, store, socket string, environment []string) []string {
	args := []string{"--die-with-parent", "--new-session", "--unshare-all", "--unshare-user", "--disable-userns", "--cap-drop", "ALL",
		"--hostname", "widgets", "--clearenv", "--ro-bind", "/usr", "/usr"}
	for _, link := range []string{"/bin", "/sbin", "/lib", "/lib64"} {
		if to, err := os.Readlink(link); err == nil {
			args = append(args, "--symlink", to, link)
		}
	}
	for _, folder := range qmlFolders {
		layer := filepath.Join(folder, "org/kde/layershell")
		if real, err := filepath.EvalSymlinks(folder); err != nil || real != folder {
			continue
		}
		if _, err := os.Stat(layer); err == nil {
			// Modules of Plasma have no use here, so they are not even there.
			args = append(args, "--tmpfs", filepath.Join(folder, "org"), "--ro-bind", layer, layer)
		}
	}
	for _, path := range []string{"/etc/fonts", "/etc/ld.so.cache", "/var/cache/fontconfig"} {
		args = append(args, "--ro-bind-try", path, path)
	}
	if zone, err := filepath.EvalSymlinks("/etc/localtime"); err == nil {
		args = append(args, "--ro-bind", zone, "/etc/localtime")
	}
	args = append(args, "--proc", "/proc", "--dev", "/dev", "--size", "33554432", "--tmpfs", "/tmp", "--dir", "/run/widgets",
		"--ro-bind", socket, "/run/widgets/wayland", "--ro-bind", store, widgetsInside, "--ro-bind", frameFolder, "/frame", "--ro-bind", self, "/helper")
	set := append([]string{"HOME=/tmp", "PATH=/usr/bin", "XDG_RUNTIME_DIR=/run/widgets", "WAYLAND_DISPLAY=wayland", "QT_QPA_PLATFORM=wayland",
		"QT_WAYLAND_SHELL_INTEGRATION=layer-shell", "QT_QUICK_BACKEND=software", "QT_FORCE_STDERR_LOGGING=1", "QML_DISABLE_DISK_CACHE=1",
		"QT_WAYLAND_DISABLE_WINDOWDECORATION=1", "MALLOC_ARENA_MAX=2", "GOMAXPROCS=2"}, environment...)
	for _, pair := range set {
		name, value, _ := strings.Cut(pair, "=")
		args = append(args, "--setenv", name, value)
	}
	return append(args, "--remount-ro", "/", "--chdir", "/", "/helper", "inside", qml, "/frame/Main.qml", "--")
}

// language gives the settings of the person that decide how words and numbers look.
func language() []string {
	var set []string
	for _, name := range []string{"LANG", "LANGUAGE", "LC_ALL", "LC_TIME", "LC_NUMERIC", "LC_MESSAGES", "TZ"} {
		if v := os.Getenv(name); v != "" {
			set = append(set, name+"="+v)
		}
	}
	return set
}

// open starts a sandbox. hear gets each message from it, one after the other, and gone is called once
// when it ended. It has to be called on the main thread: the sandbox ends with the thread that started it.
func open(context, socket, store string, limits shield.Limits, hear func(said), gone func()) (*box, error) {
	self, err := os.Executable()
	if err != nil {
		return nil, err
	}
	qml, err := player()
	if err != nil {
		return nil, err
	}
	filter, err := shield.Listen(socket, context, limits, func(text string) { note("a widget: %s", text) })
	if err != nil {
		return nil, err
	}
	pair, err := syscall.Socketpair(syscall.AF_UNIX, syscall.SOCK_STREAM|syscall.SOCK_CLOEXEC, 0)
	if err != nil {
		filter.Close()
		return nil, err
	}
	ours, theirs := os.NewFile(uintptr(pair[0]), "ours"), os.NewFile(uintptr(pair[1]), "theirs")
	defer theirs.Close()
	conn, err := net.FileConn(ours)
	ours.Close()
	if err != nil {
		filter.Close()
		return nil, err
	}
	b := &box{filter: filter, conn: conn.(*net.UnixConn), out: make(chan []byte, 256), done: make(chan struct{})}
	b.command = exec.Command(bubblewrap, arguments(self, qml, store, socket, language())...)
	b.command.ExtraFiles = []*os.File{theirs}
	b.command.Stderr = os.Stderr
	if err := b.command.Start(); err != nil {
		b.conn.Close()
		filter.Close()
		return nil, fmt.Errorf("cannot start the sandbox: %w", err)
	}
	go b.write()
	go func() {
		lines := bufio.NewScanner(b.conn)
		lines.Buffer(nil, mostLine+1)
		for lines.Scan() {
			s := said{}
			if json.Unmarshal(lines.Bytes(), &s) == nil {
				hear(s)
			}
		}
		b.stop()
		b.command.Wait()
		close(b.done)
		gone()
	}()
	return b, nil
}

func (b *box) write() {
	for {
		select {
		case line := <-b.out:
			if _, err := b.conn.Write(append(line, '\n')); err != nil {
				return
			}
		case <-b.done:
			return
		}
	}
}

// tell hands a message to the frame. It never waits: whoever does not read any more is about to be ended.
func (b *box) tell(message any) bool {
	line, err := json.Marshal(message)
	if err != nil {
		return false
	}
	select {
	case b.out <- line:
		return true
	default:
		return false
	}
}

// refused is what the filter ended it for.
func (b *box) refused() string {
	return b.filter.Ended()
}

// stop ends everything in the sandbox: its first process takes all others with it.
func (b *box) stop() {
	b.command.Process.Kill()
	b.conn.Close()
	b.filter.Close()
}
