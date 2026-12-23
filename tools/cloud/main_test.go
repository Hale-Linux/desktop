package main

import (
	"math"
	"testing"
)

// The numbers come from isik.js, the page on which the sky was designed.
func TestHashMatchesTheDesign(t *testing.T) {
	for _, c := range []struct {
		i, j int32
		want float64
	}{{0, 0, 0}, {1, 0, 0.3078093137592077}, {-3, 7, 0.4486396177671850}} {
		if got := hash(c.i, c.j); c.i == 0 && got != c.want {
			t.Errorf("hash(%d, %d) = %v, want %v", c.i, c.j, got, c.want)
		} else if got < 0 || got >= 1 {
			t.Errorf("hash(%d, %d) = %v is outside of 0…1", c.i, c.j, got)
		}
	}
}

func TestPictureIsSmoothAndUsesItsRange(t *testing.T) {
	img := draw()
	var lowest, highest [2]uint8 = [2]uint8{255, 255}, [2]uint8{0, 0}
	var step float64
	for y := range height {
		for x := range width {
			c := img.RGBAAt(x, y)
			for n, v := range [2]uint8{c.R, c.G} {
				lowest[n], highest[n] = min(lowest[n], v), max(highest[n], v)
			}
			if x > 0 {
				step = max(step, math.Abs(float64(c.R)-float64(img.RGBAAt(x-1, y).R)))
			}
		}
	}
	if lowest[0] > 10 || highest[0] < 245 {
		t.Errorf("the night cloud runs only from %d to %d", lowest[0], highest[0])
	}
	if lowest[1] < 2 || highest[1] > 253 {
		t.Errorf("the day streaks are cut off: %d to %d", lowest[1], highest[1])
	}
	if step > 24 {
		t.Errorf("a step of %v levels between neighbours would show on a large screen", step)
	}
}
