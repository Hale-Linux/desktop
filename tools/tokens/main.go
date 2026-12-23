// Command tokens turns the design tokens of Hale into a JavaScript library that QML can import.
//
//	go run ./tools/tokens < tokens/tokens.json > build/…/Tokens.js
//
// tokens.json writes colours as #RRGGBBAA, QML reads #AARRGGBB. That is the only change made to a
// value; names and structure stay as they are in the file.
package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"os"
	"regexp"
)

var colour = regexp.MustCompile(`^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$`)

// needed are the parts the desktop reads. A missing one must stop the build, not show up as a
// black rectangle on somebody's screen.
var needed = []string{"moods", "sky", "fonts", "type", "space", "radius", "line", "ring", "motion"}

func main() {
	in, err := io.ReadAll(io.LimitReader(os.Stdin, 1<<20))
	if err == nil {
		err = write(os.Stdout, in)
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, "tokens:", err)
		os.Exit(1)
	}
}

func write(w io.Writer, in []byte) error {
	var tokens map[string]any
	if err := json.Unmarshal(in, &tokens); err != nil {
		return fmt.Errorf("not valid JSON: %w", err)
	}
	var out bytes.Buffer
	out.WriteString("// Made from tokens.json by tools/tokens. Do not edit.\n.pragma library\n")
	for _, name := range needed {
		part, ok := tokens[name]
		if !ok {
			return fmt.Errorf("%q is missing", name)
		}
		if err := convert(part); err != nil {
			return fmt.Errorf("%s: %w", name, err)
		}
		text, err := json.Marshal(part)
		if err != nil {
			return err
		}
		fmt.Fprintf(&out, "var %s = %s;\n", name, text)
	}
	if err := complete(tokens["moods"]); err != nil {
		return err
	}
	_, err := out.WriteTo(w)
	return err
}

// convert rewrites the colours below v in place.
func convert(v any) error {
	object, ok := v.(map[string]any)
	if !ok {
		return nil
	}
	for key, value := range object {
		text, isText := value.(string)
		if !isText {
			if err := convert(value); err != nil {
				return fmt.Errorf("%s: %w", key, err)
			}
			continue
		}
		if len(text) == 0 || text[0] != '#' {
			continue
		}
		if !colour.MatchString(text) {
			return fmt.Errorf("%s: %q is not a colour", key, text)
		}
		if len(text) == 9 {
			object[key] = "#" + text[7:9] + text[1:7]
		}
	}
	return nil
}

// complete checks that night and day name the same colours.
func complete(v any) error {
	moods, _ := v.(map[string]any)
	night, _ := moods["night"].(map[string]any)
	day, _ := moods["day"].(map[string]any)
	if len(night) == 0 || len(day) == 0 {
		return errors.New("moods: night and day are both needed")
	}
	for name := range night {
		if _, ok := day[name]; !ok {
			return fmt.Errorf("moods: day has no %q", name)
		}
	}
	for name := range day {
		if _, ok := night[name]; !ok {
			return fmt.Errorf("moods: night has no %q", name)
		}
	}
	return nil
}
