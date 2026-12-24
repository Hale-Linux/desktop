package main

import (
	"errors"
	"fmt"
	"image"
	"image/color"
	_ "image/png"
	"math"
	"os"
	"strconv"
)

// light is the relative luminance of WCAG 2.
func light(c color.Color) float64 {
	r, g, b, _ := c.RGBA()
	linear := func(v uint32) float64 {
		x := float64(v) / 0xffff
		if x <= 0.04045 {
			return x / 12.92
		}
		return math.Pow((x+0.055)/1.055, 2.4)
	}
	return 0.2126*linear(r) + 0.7152*linear(g) + 0.0722*linear(b)
}

// between compares the lightest with the darkest point of a part of a picture.
func between(picture image.Image, part image.Rectangle) (float64, error) {
	if part.Empty() || !part.In(picture.Bounds()) {
		return 0, fmt.Errorf("%v is not in the picture %v", part, picture.Bounds())
	}
	least, most := 1.0, 0.0
	for y := part.Min.Y; y < part.Max.Y; y++ {
		for x := part.Min.X; x < part.Max.X; x++ {
			l := light(picture.At(x, y))
			least, most = min(least, l), max(most, l)
		}
	}
	return (most + 0.05) / (least + 0.05), nil
}

func contrast(args []string) error {
	if len(args) != 5 {
		return errors.New("contrast needs PICTURE X Y WIDTH HEIGHT")
	}
	var at [4]int
	for i, text := range args[1:] {
		n, err := strconv.Atoi(text)
		if err != nil {
			return err
		}
		at[i] = n
	}
	file, err := os.Open(args[0])
	if err != nil {
		return err
	}
	defer file.Close()
	picture, _, err := image.Decode(file)
	if err != nil {
		return err
	}
	c, err := between(picture, image.Rect(at[0], at[1], at[0]+at[2], at[1]+at[3]))
	if err != nil {
		return err
	}
	fmt.Printf("%.1f\n", c)
	return nil
}
