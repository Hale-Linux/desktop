package main

import (
	"context"
	"os"
	"slices"
	"time"

	"github.com/Hale-Linux/desktop/internal/feed"
	"github.com/Hale-Linux/desktop/internal/widget"
)

// sources asks the computer for what widgets want to know, and only for that. While the screen is locked
// nobody looks, so nothing is asked.
type sources struct {
	keeper *keeper
	system *feed.System
	post   func(func()) // puts something on the goroutine of the keeper
	start  time.Time
	due    map[string]time.Time // of each widget, by name
	minute time.Time
	zone   string
	asleep bool
	live   map[string]context.CancelFunc
}

func newSources(k *keeper, home string, post func(func())) *sources {
	zone, _ := os.Readlink("/etc/localtime")
	return &sources{keeper: k, system: feed.NewSystem(home), post: post, start: time.Now(), due: map[string]time.Time{}, zone: zone,
		live: map[string]context.CancelFunc{}}
}

var measured = []string{"cpu", "memory", "disk", "net"}

func (s *sources) wanted(name string) bool {
	return !s.asleep && slices.ContainsFunc(s.keeper.look.Widgets, func(p widget.Placed) bool {
		return slices.Contains(p.Manifest.Data, name) && !s.keeper.stopped(p)
	})
}

// changed follows a new design or the lock: what tells by itself is listened to while it is wanted.
func (s *sources) changed() {
	for name, watch := range map[string]func(context.Context) error{
		"battery": func(ctx context.Context) error {
			return feed.WatchBattery(ctx, func(v feed.Battery) { s.post(func() { s.keeper.data("battery", v) }) })
		},
		"volume": func(ctx context.Context) error {
			return feed.WatchVolume(ctx, func(v feed.Volume) { s.post(func() { s.keeper.data("volume", v) }) })
		},
	} {
		stop, running := s.live[name]
		switch wanted := s.wanted(name); {
		case wanted && !running:
			ctx, cancel := context.WithCancel(context.Background())
			s.live[name] = cancel
			go func() {
				if err := watch(ctx); err != nil && ctx.Err() == nil {
					note("%s: %v", name, err)
				}
			}()
		case !wanted && running:
			stop()
			delete(s.live, name)
		}
	}
	s.minute = time.Time{}
}

// tick measures what is due and says when the next thing is.
func (s *sources) tick(now time.Time) time.Time {
	next := now.Add(time.Hour)
	if s.asleep {
		return next
	}
	soon := func(t time.Time) {
		if t.Before(next) {
			next = t
		}
	}
	if s.wanted("time") { // once a minute; who shows seconds counts them itself
		if minute := now.Truncate(time.Minute); !minute.Equal(s.minute) {
			s.minute = minute
			s.keeper.data("time", map[string]int64{"at": now.UnixMilli()})
			if zone, _ := os.Readlink("/etc/localtime"); zone != s.zone {
				s.zone = zone
				s.keeper.rest() // the zone is read once, when a program starts
			}
		}
		soon(now.Truncate(time.Minute).Add(time.Minute))
	}
	for _, name := range measured {
		if !s.wanted(name) {
			delete(s.due, name)
			continue
		}
		if !now.Before(s.due[name]) {
			if value, ok := s.measure(name, now); ok {
				s.keeper.data(name, value)
			}
			s.due[name] = now.Add(s.every(name))
		}
		soon(s.due[name])
	}
	return next
}

// every is what the most curious widget asked for.
func (s *sources) every(name string) time.Duration {
	least := 3600
	for _, p := range s.keeper.look.Widgets {
		if slices.Contains(p.Manifest.Data, name) {
			least = min(least, p.Manifest.Every)
		}
	}
	return time.Duration(least) * time.Second
}

func (s *sources) measure(name string, now time.Time) (any, bool) {
	switch name {
	case "cpu":
		return both(s.system.CPU())
	case "memory":
		return both(s.system.Memory())
	case "disk":
		return both(s.system.Disk())
	}
	return both(s.system.Net(now.Sub(s.start).Seconds() + 1))
}

func both[T any](v T, ok bool) (any, bool) { return v, ok }
