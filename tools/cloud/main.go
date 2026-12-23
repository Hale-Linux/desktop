// Command cloud draws the thin cloud in front of the halo, once, as a small picture.
//
//	go run ./tools/cloud > build/…/cloud.png
//
// The wallpaper stretches it over the screen and lights it in a shader. Red holds the cloud of the
// night: one field that the ring, its glow and the sky share, so they brighten and fade together.
// Green holds the level streaks of the morning, 128 being the average. Both are smooth, so 480 x 270
// points are enough for any screen, and computing them here keeps the shader small and the picture
// the same on every graphics card.
package main

import (
	"fmt"
	"image"
	"image/color"
	"image/png"
	"math"
	"os"
)

const (
	width, height = 480, 270
	// the sizes below are pixels of the reference picture, 1920 x 1080
	scale = 1920 / width
)

func main() {
	enc := png.Encoder{CompressionLevel: png.BestCompression}
	if err := enc.Encode(os.Stdout, draw()); err != nil {
		fmt.Fprintln(os.Stderr, "cloud:", err)
		os.Exit(1)
	}
}

func draw() *image.RGBA {
	night, day := make([]float64, width*height), make([]float64, width*height)
	var sum, squares float64
	for y := range height {
		for x := range width {
			i := y*width + x
			night[i] = nightCloud(float64(x*scale), float64(y*scale))
			day[i] = dayCloud(float64(x)/width, float64(y)/height)
			sum += day[i]
			squares += day[i] * day[i]
		}
	}
	mean := sum / float64(len(day))
	deviation := math.Sqrt(squares/float64(len(day)) - mean*mean)

	img := image.NewRGBA(image.Rect(0, 0, width, height))
	for i := range night {
		// four deviations to each side fit into one byte
		streak := 0.5 + (day[i]-mean)/deviation/8
		img.SetRGBA(i%width, i/width, color.RGBA{R: level(night[i]), G: level(streak), A: 255})
	}
	return img
}

func level(v float64) uint8 {
	return uint8(math.Round(255 * min(1, max(0, v))))
}

// hash gives every point of the lattice its own number between 0 and 1.
func hash(i, j int32) float64 {
	h := uint32(i)*374761393 + uint32(j)*668265263
	h = (h ^ h>>13) * 1274126177
	return float64(h^h>>16) / (1 << 32)
}

func ease(t float64) float64 { return t * t * t * (t*(t*6-15) + 10) }

func noise(x, y float64) float64 {
	i, j := math.Floor(x), math.Floor(y)
	f, g := ease(x-i), ease(y-j)
	a, b := hash(int32(i), int32(j)), hash(int32(i)+1, int32(j))
	c, d := hash(int32(i), int32(j)+1), hash(int32(i)+1, int32(j)+1)
	return a + (b-a)*f + (c-a)*g + (a-b-c+d)*f*g
}

// layered adds n octaves of noise, each half as strong as the one before.
func layered(x, y float64, n int) float64 {
	var sum, total float64
	for amplitude := 0.5; n > 0; n-- {
		sum += amplitude * noise(x, y)
		total += amplitude
		amplitude /= 2
		x, y = x*2.03+17.1, y*2.03+9.7
	}
	return sum / total
}

func smooth(from, to, x float64) float64 {
	x = min(1, max(0, (x-from)/(to-from)))
	return x * x * (3 - 2*x)
}

// nightCloud is a warped field of long, slightly tilted veils.
func nightCloud(x, y float64) float64 {
	const tilt = -0.34
	warpX := layered(x/620+3.1, y/620+7.7, 2) - 0.5
	warpY := layered(x/540+21.4, y/540+2.2, 2) - 0.5
	u := x*math.Cos(tilt) + y*math.Sin(tilt) + warpX*340
	v := -x*math.Sin(tilt) + y*math.Cos(tilt) + warpY*190
	return smooth(0.33, 0.68, 0.66*layered(u/980+5.3, v/230+1.9, 4)+0.34*layered(u/520+40.2, v/74+13.3, 3))
}

// dayCloud is level streaks, three times as wide as high. x and y run from 0 to 1.
func dayCloud(x, y float64) float64 {
	var sum float64
	strength := 1.0
	for octave := range 4 {
		cells := math.Exp2(float64(octave))
		sum += strength * noise(x*3*cells+31.7*float64(octave), y*9*cells+12.3*float64(octave))
		strength *= 0.55
	}
	return sum
}
