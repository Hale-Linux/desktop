package main

import (
	"math"
	"testing"
)

// The numbers in the two tables were computed with isik.js, the page on which the sky was designed.
func TestHashMatchesTheDesign(t *testing.T) {
	for _, c := range []struct {
		i, j int32
		want float64
	}{{0, 0, 0}, {1, 0, 0.5081244609318674}, {-3, 7, 0.031008727615699172}} {
		if got := hash(c.i, c.j); got != c.want {
			t.Errorf("hash(%d, %d) = %v, want %v", c.i, c.j, got, c.want)
		}
	}
}

func TestCloudMatchesTheDesign(t *testing.T) {
	for _, c := range []struct{ x, y, want float64 }{
		{0, 0, 0.0008868394551164089},
		{960, 540, 0.4782271191346886},
		{1504, 856, 0.6587987941778717},
		{400, 200, 0.36577905091244073},
		{1200, 300, 0.1502752496632574},
	} {
		if got := nightCloud(c.x, c.y); math.Abs(got-c.want) > 1e-12 {
			t.Errorf("the cloud at %v, %v is %v, want %v", c.x, c.y, got, c.want)
		}
	}
}

// The screen shows the small picture stretched. Between its points that must be hard to tell from the
// cloud itself.
func TestPictureIsFineEnough(t *testing.T) {
	img := draw()
	var worst, sum float64
	n := 0
	for y := 0; y < height-1; y++ {
		for x := 0; x < width-1; x++ {
			stretched := (float64(img.RGBAAt(x, y).R) + float64(img.RGBAAt(x+1, y).R) +
				float64(img.RGBAAt(x, y+1).R) + float64(img.RGBAAt(x+1, y+1).R)) / 4
			real := 255 * nightCloud((float64(x)+0.5)*scale, (float64(y)+0.5)*scale)
			worst, sum, n = max(worst, math.Abs(stretched-real)), sum+math.Abs(stretched-real), n+1
		}
	}
	if worst > 6 || sum/float64(n) > 0.6 {
		t.Errorf("stretching changes the cloud by up to %.1f of 255 levels, %.2f on average", worst, sum/float64(n))
	}
}

func TestPictureUsesItsRange(t *testing.T) {
	img := draw()
	lowest, highest := [2]uint8{255, 255}, [2]uint8{}
	for i := 0; i < len(img.Pix); i += 4 {
		for n := range 2 {
			lowest[n], highest[n] = min(lowest[n], img.Pix[i+n]), max(highest[n], img.Pix[i+n])
		}
	}
	if lowest[0] > 10 || highest[0] < 245 {
		t.Errorf("the night cloud runs only from %d to %d", lowest[0], highest[0])
	}
	if lowest[1] < 2 || highest[1] > 253 {
		t.Errorf("the day streaks are cut off: %d to %d", lowest[1], highest[1])
	}
}
