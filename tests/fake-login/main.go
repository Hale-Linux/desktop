// Command fake-login stands where the login service of the system stands, so that a session of the tests can
// offer to sleep, to restart and to shut down. It only says what it was asked for.
package main

import (
	"fmt"
	"os"

	"github.com/godbus/dbus/v5"
	"github.com/godbus/dbus/v5/prop"
)

const (
	name = "org.freedesktop.login1"
	path = "/org/freedesktop/login1"
	kind = name + ".Manager"
)

type manager struct{}

func (manager) CanPowerOff() (string, *dbus.Error)             { return "yes", nil }
func (manager) CanReboot() (string, *dbus.Error)               { return "yes", nil }
func (manager) CanSuspend() (string, *dbus.Error)              { return "yes", nil }
func (manager) CanHibernate() (string, *dbus.Error)            { return "no", nil }
func (manager) CanHybridSleep() (string, *dbus.Error)          { return "no", nil }
func (manager) CanSuspendThenHibernate() (string, *dbus.Error) { return "no", nil }
func (manager) Suspend(bool) *dbus.Error                       { fmt.Println("suspend"); return nil }

func run() error {
	conn, err := dbus.Connect(os.Getenv("DBUS_SYSTEM_BUS_ADDRESS"))
	if err != nil {
		return err
	}
	defer conn.Close()
	if err := conn.Export(manager{}, path, kind); err != nil {
		return err
	}
	if _, err := prop.Export(conn, path, prop.Map{kind: {"PreparingForSleep": {Value: false}}}); err != nil {
		return err
	}
	if reply, err := conn.RequestName(name, dbus.NameFlagDoNotQueue); err != nil || reply != dbus.RequestNameReplyPrimaryOwner {
		return fmt.Errorf("the name is taken: %v", err)
	}
	fmt.Println("ready")
	<-conn.Context().Done()
	return nil
}

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, "fake-login:", err)
		os.Exit(1)
	}
}
