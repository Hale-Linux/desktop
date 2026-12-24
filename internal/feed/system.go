// Package feed knows the small things that widgets show: how busy the computer is, how full, how loud.
// Each source is only asked while a widget wants it.
package feed

import (
	"bufio"
	"bytes"
	"io/fs"
	"os"
	"strconv"
	"strings"
	"syscall"
)

// System reads what the kernel says. Root is the folder that holds proc and sys.
type System struct {
	Root fs.FS
	Home string

	busy, whole uint64
	down, up    uint64
	at          float64
}

// NewSystem looks at this computer.
func NewSystem(home string) *System { return &System{Root: os.DirFS("/"), Home: home} }

// CPU is how busy the processor was since the last call, in percent.
type CPU struct {
	Percent float64 `json:"percent"`
	Cores   int     `json:"cores"`
}

// CPU reads the processor. The first answer counts from the start of the computer.
func (s *System) CPU() (CPU, bool) {
	data, err := fs.ReadFile(s.Root, "proc/stat")
	if err != nil {
		return CPU{}, false
	}
	cpu := CPU{}
	var busy, whole uint64
	for line := range strings.Lines(string(data)) {
		fields := strings.Fields(line)
		if len(fields) < 5 || !strings.HasPrefix(fields[0], "cpu") {
			continue
		}
		if fields[0] != "cpu" {
			cpu.Cores++
			continue
		}
		for i, field := range fields[1:min(len(fields), 9)] { // guests are part of user already
			v, _ := strconv.ParseUint(field, 10, 64)
			whole += v
			if i != 3 && i != 4 { // idle and waiting for a disk
				busy += v
			}
		}
	}
	if whole > s.whole && busy >= s.busy {
		cpu.Percent = tenth(100 * float64(busy-s.busy) / float64(whole-s.whole))
	}
	s.busy, s.whole = busy, whole
	return cpu, whole > 0
}

// Room is how much of something is used, in bytes.
type Room struct {
	Used    uint64  `json:"used"`
	Total   uint64  `json:"total"`
	Percent float64 `json:"percent"`
}

func room(total, free uint64) (Room, bool) {
	if total == 0 || free > total {
		return Room{}, false
	}
	return Room{Used: total - free, Total: total, Percent: tenth(100 * float64(total-free) / float64(total))}, true
}

// Memory reads the memory.
func (s *System) Memory() (Room, bool) {
	data, err := fs.ReadFile(s.Root, "proc/meminfo")
	if err != nil {
		return Room{}, false
	}
	values := map[string]uint64{}
	lines := bufio.NewScanner(bytes.NewReader(data))
	for lines.Scan() {
		if fields := strings.Fields(lines.Text()); len(fields) >= 2 {
			v, _ := strconv.ParseUint(fields[1], 10, 64)
			values[fields[0]] = v << 10
		}
	}
	return room(values["MemTotal:"], values["MemAvailable:"])
}

// Disk is the room where the files of the person lie.
func (s *System) Disk() (Room, bool) {
	at := syscall.Statfs_t{}
	if err := syscall.Statfs(s.Home, &at); err != nil {
		return Room{}, false
	}
	size := uint64(at.Bsize)
	return room((at.Blocks-at.Bfree+at.Bavail)*size, at.Bavail*size)
}

// Net is the speed of the network since the last call, in bytes per second.
type Net struct {
	Down uint64 `json:"down"`
	Up   uint64 `json:"up"`
}

// Net reads the network. now counts seconds from any beginning.
func (s *System) Net(now float64) (Net, bool) {
	data, err := fs.ReadFile(s.Root, "proc/net/dev")
	if err != nil {
		return Net{}, false
	}
	var down, up uint64
	for line := range strings.Lines(string(data)) {
		name, rest, ok := strings.Cut(line, ":")
		fields := strings.Fields(rest)
		if name = strings.TrimSpace(name); !ok || len(fields) < 9 || !s.real(name) {
			continue
		}
		d, _ := strconv.ParseUint(fields[0], 10, 64)
		u, _ := strconv.ParseUint(fields[8], 10, 64)
		down, up = down+d, up+u
	}
	net, past := Net{}, now-s.at
	if s.at > 0 && past > 0 && down >= s.down && up >= s.up {
		net = Net{Down: uint64(float64(down-s.down) / past), Up: uint64(float64(up-s.up) / past)}
	}
	s.down, s.up, s.at = down, up, now
	return net, true
}

// real is a network card. What goes through a tunnel or a bridge also goes through a card, and would count twice.
func (s *System) real(name string) bool {
	_, err := fs.Stat(s.Root, "sys/class/net/"+name+"/device")
	return err == nil
}

func tenth(v float64) float64 { return float64(int(v*10+0.5)) / 10 }
