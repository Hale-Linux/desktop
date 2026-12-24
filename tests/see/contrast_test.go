package main

import (
	"image"
	"image/color"
	"math"
	"testing"
)

func TestBetween(t *testing.T) {
	picture := image.NewGray(image.Rect(0, 0, 4, 4))
	picture.Set(1, 1, color.White)
	if c, err := between(picture, picture.Bounds()); err != nil || math.Abs(c-21) > 0.01 {
		t.Errorf("white on black is %v, %v", c, err)
	}
	if c, err := between(picture, image.Rect(2, 2, 4, 4)); err != nil || c != 1 {
		t.Errorf("one colour is %v, %v", c, err)
	}
	if _, err := between(picture, image.Rect(3, 3, 9, 9)); err == nil {
		t.Error("a part outside of the picture was measured")
	}
}
