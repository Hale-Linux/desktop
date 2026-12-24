package main

import (
	"context"
	_ "embed"
	"errors"
	"fmt"
	"os"
	"os/signal"
	"path/filepath"
	"strings"
	"syscall"
	"time"

	"github.com/godbus/dbus/v5"
)

//go:embed mend.js
var mendScript string

const (
	evaluate = "org.kde.PlasmaShell.evaluateScript"
	tries    = 10
)

// marker remembers that this person has the strip. Only then a strip that is gone is a loss and not
// a choice.
func marker() (string, error) {
	base := os.Getenv("XDG_STATE_HOME")
	if !filepath.IsAbs(base) {
		home, err := os.UserHomeDir()
		if err != nil {
			return "", err
		}
		base = filepath.Join(home, ".local", "state")
	}
	return filepath.Join(base, "hale", "strip"), nil
}

// mend asks Plasma to look at the strip until it has an answer. It returns what was found.
func mend(ctx context.Context, conn *dbus.Conn, mark string, pause time.Duration) (string, error) {
	_, err := os.Stat(mark)
	had := err == nil
	var trouble error
	for try := 1; try <= tries; try++ {
		if try > 1 {
			select {
			case <-ctx.Done():
				return "", ctx.Err()
			case <-time.After(pause):
			}
		}
		script := fmt.Sprintf("const had = %t, last = %t;\n%s", had, try == tries, mendScript)
		call, cancel := context.WithTimeout(ctx, 20*time.Second)
		var said string
		trouble = conn.Object(shell, shellPath).CallWithContext(call, evaluate, dbus.FlagNoAutoStart, script).Store(&said)
		cancel()
		if trouble != nil {
			continue
		}
		switch said = strings.TrimSpace(said); said {
		case "wait":
			trouble = errors.New("there is no strip")
		case "other":
			return said, nil
		case "whole", "mended":
			if had {
				return said, nil
			}
			if err := os.MkdirAll(filepath.Dir(mark), 0o700); err != nil {
				return said, err
			}
			return said, os.WriteFile(mark, nil, 0o600)
		default:
			return "", fmt.Errorf("plasma did not understand: %.200q", said)
		}
	}
	return "", trouble
}

func runMend() error {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	mark, err := marker()
	if err != nil {
		return err
	}
	conn, err := dbus.ConnectSessionBus()
	if err != nil {
		return fmt.Errorf("no session bus: %w", err)
	}
	defer conn.Close()
	found, err := mend(ctx, conn, mark, time.Second)
	if found != "" {
		fmt.Println("the strip:", found)
	}
	return err
}
