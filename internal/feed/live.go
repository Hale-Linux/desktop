package feed

import (
	"bufio"
	"context"
	"os/exec"
	"strconv"
	"strings"
	"time"

	"github.com/godbus/dbus/v5"
)

// Battery is what UPower says about all batteries together.
type Battery struct {
	Present  bool `json:"present"`
	Percent  int  `json:"percent"`
	Charging bool `json:"charging"`
}

const (
	upower  = "org.freedesktop.UPower"
	display = dbus.ObjectPath("/org/freedesktop/UPower/devices/DisplayDevice")
	device  = "org.freedesktop.UPower.Device"
	changed = "org.freedesktop.DBus.Properties"
)

// WatchBattery tells about the battery, now and whenever something changes, until ctx ends.
func WatchBattery(ctx context.Context, tell func(Battery)) error {
	conn, err := dbus.ConnectSystemBus(dbus.WithContext(ctx))
	if err != nil {
		return err
	}
	defer conn.Close()
	if err := conn.AddMatchSignal(dbus.WithMatchSender(upower), dbus.WithMatchObjectPath(display), dbus.WithMatchInterface(changed)); err != nil {
		return err
	}
	signals := make(chan *dbus.Signal, 8)
	conn.Signal(signals)
	last, first := Battery{}, true
	for {
		all := map[string]dbus.Variant{}
		if err := conn.Object(upower, display).CallWithContext(ctx, changed+".GetAll", 0, device).Store(&all); err != nil {
			return err
		}
		if now := battery(all); first || now != last {
			last, first = now, false
			tell(now)
		}
		select {
		case <-ctx.Done():
			return nil
		case _, ok := <-signals:
			if !ok {
				return nil
			}
		}
	}
}

func battery(all map[string]dbus.Variant) Battery {
	present, _ := all["IsPresent"].Value().(bool)
	percent, _ := all["Percentage"].Value().(float64)
	state, _ := all["State"].Value().(uint32)
	// 1 charging, 4 full, 5 about to charge
	return Battery{Present: present, Percent: int(max(0, min(percent, 100)) + 0.5), Charging: state == 1 || state == 4 || state == 5}
}

// Volume is how loud the speakers are.
type Volume struct {
	Percent int  `json:"percent"`
	Muted   bool `json:"muted"`
}

// WatchVolume tells about the volume, now and whenever something changes, until ctx ends.
func WatchVolume(ctx context.Context, tell func(Volume)) error {
	watch := exec.CommandContext(ctx, "pactl", "subscribe")
	watch.Env = append(watch.Environ(), "LC_ALL=C")
	out, err := watch.StdoutPipe()
	if err != nil {
		return err
	}
	if err := watch.Start(); err != nil {
		return err
	}
	defer watch.Wait()
	last, first := Volume{}, true
	look := func() {
		ctx, cancel := context.WithTimeout(ctx, 3*time.Second)
		defer cancel()
		said, err := exec.CommandContext(ctx, "wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@").Output()
		if now, ok := volume(string(said)); err == nil && ok && (first || now != last) {
			last, first = now, false
			tell(now)
		}
	}
	look()
	lines := bufio.NewScanner(out)
	for lines.Scan() {
		if line := lines.Text(); strings.Contains(line, " on sink #") || strings.Contains(line, " on server") {
			look()
		}
	}
	return nil
}

// volume reads "Volume: 0.40 [MUTED]".
func volume(said string) (Volume, bool) {
	fields := strings.Fields(said)
	if len(fields) < 2 || fields[0] != "Volume:" {
		return Volume{}, false
	}
	v, err := strconv.ParseFloat(fields[1], 64)
	if err != nil || v < 0 || v > 10 {
		return Volume{}, false
	}
	return Volume{Percent: int(v*100 + 0.5), Muted: strings.Contains(said, "[MUTED]")}, true
}
