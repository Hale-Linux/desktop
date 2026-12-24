package feed

import (
	"testing"
	"testing/fstest"

	"github.com/godbus/dbus/v5"
)

func file(text string) *fstest.MapFile { return &fstest.MapFile{Data: []byte(text)} }

func TestSystem(t *testing.T) {
	root := fstest.MapFS{
		"proc/stat":                 file("cpu  100 0 100 800 0 0 0 0 50 0\ncpu0 50 0 50 400 0\ncpu1 50 0 50 400 0\nintr 5\n"),
		"proc/meminfo":              file("MemTotal:       1000 kB\nMemFree:  10 kB\nMemAvailable:    250 kB\n"),
		"proc/net/dev":              file("Inter-| Receive\n face |bytes\n    lo: 999 0 0 0 0 0 0 0 999 0\n  eth0:1000 0 0 0 0 0 0 0 500 0 0\n  tun0: 7000 0 0 0 0 0 0 0 7000 0\n"),
		"sys/class/net/eth0/device": file(""),
	}
	s := &System{Root: root, Home: t.TempDir()}
	if cpu, ok := s.CPU(); !ok || cpu.Percent != 20 || cpu.Cores != 2 {
		t.Errorf("cpu %+v", cpu)
	}
	root["proc/stat"] = file("cpu  150 0 100 850 0 0 0 0 90 0\n")
	if cpu, _ := s.CPU(); cpu.Percent != 50 {
		t.Errorf("cpu later %+v", cpu)
	}
	if cpu, _ := s.CPU(); cpu.Percent != 0 {
		t.Errorf("cpu without time in between %+v", cpu)
	}
	if m, ok := s.Memory(); !ok || m.Percent != 75 || m.Total != 1000<<10 {
		t.Errorf("memory %+v", m)
	}
	if n, ok := s.Net(10); !ok || n.Down != 0 {
		t.Errorf("the first look has no speed: %+v", n)
	}
	root["proc/net/dev"] = file("eth0: 5000 0 0 0 0 0 0 0 1500 0 0\n")
	if n, _ := s.Net(12); n.Down != 2000 || n.Up != 500 {
		t.Errorf("net %+v", n)
	}
	root["proc/net/dev"] = file("eth0: 10 0 0 0 0 0 0 0 10 0 0\n")
	if n, _ := s.Net(14); n.Down != 0 || n.Up != 0 {
		t.Errorf("counters that began again: %+v", n)
	}
	if d, ok := s.Disk(); !ok || d.Total == 0 || d.Used > d.Total {
		t.Errorf("disk %+v", d)
	}
	empty := &System{Root: fstest.MapFS{}, Home: "/does/not/exist"}
	_, a := empty.CPU()
	_, b := empty.Memory()
	_, c := empty.Net(1)
	_, d := empty.Disk()
	if a || b || c || d {
		t.Error("something was measured where nothing is")
	}
}

func TestVolume(t *testing.T) {
	for said, want := range map[string]Volume{"Volume: 0.40\n": {40, false}, "Volume: 1.25 [MUTED]\n": {125, true}} {
		if got, ok := volume(said); !ok || got != want {
			t.Errorf("%q: %+v", said, got)
		}
	}
	for _, said := range []string{"", "Volume:", "Volume: x", "Volume: -1", "Error 5", "Volume: 99"} {
		if _, ok := volume(said); ok {
			t.Errorf("%q was understood", said)
		}
	}
}

func TestBattery(t *testing.T) {
	v := dbus.MakeVariant
	got := battery(map[string]dbus.Variant{"IsPresent": v(true), "Percentage": v(79.6), "State": v(uint32(1))})
	if (got != Battery{Present: true, Percent: 80, Charging: true}) {
		t.Errorf("%+v", got)
	}
	if got := battery(map[string]dbus.Variant{"Percentage": v("x")}); (got != Battery{}) {
		t.Errorf("a broken answer: %+v", got)
	}
}
