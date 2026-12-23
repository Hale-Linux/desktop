package main

import (
	"bytes"
	"cmp"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestShippedTokens(t *testing.T) {
	in, err := os.ReadFile("../../tokens/tokens.json")
	if err != nil {
		t.Fatal(err)
	}
	var out bytes.Buffer
	if err := write(&out, in); err != nil {
		t.Fatal(err)
	}
	for _, want := range []string{`"hairline":"#1AECE9E3"`, `"sky":"#1A1C1F"`, `var radius = 5;`, `"turnSeconds":3.6`} {
		if !strings.Contains(out.String(), want) {
			t.Errorf("the library does not contain %s", want)
		}
	}
}

// The copy in this repository must not drift away from the original next door, or in HALE_BRAND.
func TestSameAsBrand(t *testing.T) {
	brand, err := os.ReadFile(filepath.Join(cmp.Or(os.Getenv("HALE_BRAND"), "../../../brand"), "tokens.json"))
	if err != nil {
		t.Skip("the brand repository is not next to this one")
	}
	own, err := os.ReadFile("../../tokens/tokens.json")
	if err != nil {
		t.Fatal(err)
	}
	if !bytes.Equal(brand, own) {
		t.Error("tokens/tokens.json differs from brand/tokens.json: copy it again")
	}
}

func TestRejects(t *testing.T) {
	for name, in := range map[string]string{
		"nothing":       ``,
		"no moods":      `{"sky":{}}`,
		"broken colour": `{"moods":{"night":{"a":"#12"},"day":{"a":"#123456"}}}`,
		"uneven moods":  `{"moods":{"night":{"a":"#123456"},"day":{"b":"#123456"}},"sky":{},"fonts":{},"type":{},"space":[],"radius":5,"line":{},"ring":{},"motion":{}}`,
	} {
		if err := write(&bytes.Buffer{}, []byte(in)); err == nil {
			t.Errorf("%s: accepted", name)
		}
	}
}
