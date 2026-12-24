// Command fake-session plays org.halelinux.Session1 for pictures and tests of the desktop.
//
//	fake-session [-scene idle] [-mood night] [-lang tr]
//
// It answers like contract 4 describes, from invented data, and touches nothing on the computer.
// While it runs the scene can be changed with
//
//	gdbus call --session -d org.halelinux.Session1 -o /org/halelinux/Session1 -m org.halelinux.Fake1.Scene waiting
package main

import (
	"flag"
	"fmt"
	"os"
	"os/signal"
	"slices"
	"strings"
	"syscall"
)

func main() {
	scene := flag.String("scene", "idle", "one of: "+strings.Join(sceneNames(), ", "))
	mood := flag.String("mood", "night", "night or day")
	lang := flag.String("lang", "tr", "tr or en")
	look := flag.String("look", "", "a file with what the person changed about the looks, look.json")
	flag.Parse()

	if err := run(*scene, *mood, *lang, *look); err != nil {
		fmt.Fprintln(os.Stderr, "fake-session:", err)
		os.Exit(1)
	}
}

func run(scene, mood, lang, look string) error {
	if !slices.Contains([]string{"night", "day"}, mood) {
		return fmt.Errorf("the mood is night or day, not %q", mood)
	}
	if !slices.Contains([]string{"tr", "en"}, lang) {
		return fmt.Errorf("the language is tr or en, not %q", lang)
	}
	s := newStage(mood, lang)
	if look != "" {
		design, err := os.ReadFile(look)
		if err != nil {
			return err
		}
		s.look = string(design)
	}
	if err := s.set(scene); err != nil {
		return err
	}
	bus, err := serve(s)
	if err != nil {
		return err
	}
	defer bus.Close()

	stop := make(chan os.Signal, 1)
	signal.Notify(stop, os.Interrupt, syscall.SIGTERM)
	<-stop
	return nil
}
