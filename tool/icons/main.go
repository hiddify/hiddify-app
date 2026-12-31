// Draws the app's window and tray icons from the logo, each size on its own with the straight edges on
// whole pixels, so they are sharp at every scale. Run it again after the logo or a color changes:
//
//	go run tool/icons/main.go .
//
// windows/runner/resources/app_icon.ico (the exe's and the packages' icon) is not made here.
package main

import (
	"bytes"
	"encoding/binary"
	"image"
	"image/color"
	"image/png"
	"math"
	"os"
	"path/filepath"
	"sort"
	"strconv"
)

const (
	connected = 0x44A334 // the connect button's green (ConnectionButtonTheme.connectedColor)
	brand     = 0x455FE9 // the logo's blue; idle on a light bar
	brandDark = 0x0099FF // idle on a dark bar
	pending   = 0xDD8500 // on the way, or connected with no proxy that answers
	failed    = 0xE5484D // the connection failed
)

// The service modes' letters. Each color reads on light and on dark bars, and on neither looks like the logo's.
var modes = []struct {
	file   string
	letter byte
	color  uint32
}{
	{"vpn", 'V', 0x2B8AF7},
	{"proxy", 'P', 0xE8600A},
	{"system_proxy", 'S', 0xB061F5},
	{"router", 'R', 0xEE4B9B},
}

// 16 to 64: the tray, the title bar and the taskbar at 100% to 400%; the larger ones for the rest.
var icoSizes = []int{16, 20, 24, 28, 32, 40, 48, 56, 64, 96, 128, 256}

type point struct{ x, y float64 }

// The paths of assets/images/logo.svg, in its 64x64 box.
var logoPaths = []string{
	"M47.1582 14.4283C47.1582 13.8368 47.4684 13.2886 47.9757 12.9842L61.4494 4.89891C62.5721 4.22529 64.0003 5.03389 64.0003 6.34306V20.2103C64.0003 21.1405 63.2461 21.8945 62.3161 21.8945H48.8424C47.9124 21.8945 47.1582 21.1405 47.1582 20.2103V14.4283Z",
	"M24.3966 26.4593C23.8893 26.7637 23.5789 27.3118 23.5789 27.9034V43.7921L23.5789 45.4751L23.5789 45.4763L23.5789 48.0001C23.5789 48.9301 22.8249 49.6001 21.8947 49.6001H18.5263C17.5962 49.6001 16.8421 48.9301 16.8421 48.0001V45.4751V34.976C16.8421 33.6669 15.4139 32.8583 14.2913 33.5319L0.817607 41.6171C0.310362 41.9216 0 42.4696 0 43.0615V60.6342C0 61.5642 0.754048 62.3184 1.68421 62.3184H15.1579C16.0881 62.3184 16.8421 61.5642 16.8421 60.6342V58.9488V56.8314C16.8421 55.9011 17.5962 55.3376 18.5263 55.3376H21.8947C22.8249 55.3376 23.5789 55.9011 23.5789 56.8314V58.9488L23.5789 60.6342C23.5789 61.5642 24.333 62.3184 25.2632 62.3184H38.7368C39.6669 62.3184 40.4211 61.5642 40.4211 60.6342V45.4763V43.7921V19.8182C40.4211 18.509 38.9928 17.7004 37.8701 18.374L24.3966 26.4593Z",
	"M47.1592 28.7999V60.7999C47.1592 61.6836 47.9132 62.3999 48.8434 62.3999H62.3171C63.2472 62.3999 64.0013 61.6836 64.0013 60.7999V28.7999C64.0013 27.9162 63.2472 27.1999 62.3171 27.1999H48.8434C47.9132 27.1999 47.1592 27.9162 47.1592 28.7999Z",
}

// The logo's straight edges: its three bars and the gaps between them, and across: the top, the gap
// of the "i", the bridge of the "H" and the bottom.
var (
	edgesX = []float64{0, 16.8421, 23.5789, 40.4211, 47.1582, 64}
	edgesY = []float64{4.7, 21.8945, 27.2, 49.6, 55.3376, 62.35}
)

// fit returns where those edges go in a picture of |size| pixels.
func fit(size int) (xs, ys []float64) {
	full := float64(size)
	s := full / 64
	bar := math.Round(edgesX[1] * s)
	gap := math.Round((full - 3*bar) / 2)
	if gap < 1 || 3*bar+2*gap > full {
		bar = math.Floor((full - 2*math.Max(1, math.Round(6.737*s))) / 3)
		gap = math.Floor((full - 3*bar) / 2)
	}
	left := math.Floor((full - 3*bar - 2*gap) / 2)
	xs = []float64{left, left + bar, left + bar + gap, left + 2*bar + gap, left + 2*bar + 2*gap, left + 3*bar + 2*gap}
	line := math.Max(1, math.Round(5.5*s))
	iGap, bridge := math.Round(edgesY[1]*s), math.Round(edgesY[3]*s)
	ys = []float64{edgesY[0] * s, iGap, iGap + line, bridge, bridge + line, math.Round(edgesY[5] * s)}
	return xs, ys
}

// warp maps v by the piecewise linear function through (from[i], to[i]).
func warp(v float64, from, to []float64) float64 {
	i := min(max(sort.SearchFloat64s(from, v)-1, 0), len(from)-2)
	return to[i] + (v-from[i])*(to[i+1]-to[i])/(from[i+1]-from[i])
}

// flatten turns an SVG path of M, L, H, V and C commands into a polygon.
func flatten(d string) []point {
	var out []point
	var at point
	i := 0
	number := func() float64 {
		for d[i] == ' ' || d[i] == ',' {
			i++
		}
		start := i
		for i < len(d) && (d[i] == '-' || d[i] == '.' || d[i] >= '0' && d[i] <= '9') {
			i++
		}
		v, err := strconv.ParseFloat(d[start:i], 64)
		check(err)
		return v
	}
	for i < len(d) {
		command := d[i]
		i++
		switch command {
		case 'M', 'L':
			at = point{number(), number()}
			out = append(out, at)
		case 'H':
			at.x = number()
			out = append(out, at)
		case 'V':
			at.y = number()
			out = append(out, at)
		case 'C':
			a, b, end := point{number(), number()}, point{number(), number()}, point{number(), number()}
			for k := 1; k <= 12; k++ {
				t := float64(k) / 12
				u := 1 - t
				out = append(out, point{
					u*u*u*at.x + 3*u*u*t*a.x + 3*u*t*t*b.x + t*t*t*end.x,
					u*u*u*at.y + 3*u*u*t*a.y + 3*u*t*t*b.y + t*t*t*end.y,
				})
			}
			at = end
		}
	}
	return out
}

func arc(cx, cy, rx, ry, from, to float64) []point {
	var out []point
	for k := 0; k <= 24; k++ {
		a := (from + (to-from)*float64(k)/24) * math.Pi / 180
		out = append(out, point{cx + rx*math.Cos(a), cy + ry*math.Sin(a)})
	}
	return out
}

// letterLines returns the center lines of a letter that fills the box w x h with lines |t| thick.
func letterLines(letter byte, w, h, t float64) [][]point {
	l, r, u, d := t/2, w-t/2, t/2, h-t/2
	switch letter {
	case 'V':
		return [][]point{{{l, u}, {w / 2, d}, {r, u}}}
	case 'P', 'R':
		m := math.Round(h*0.62-t/2) + t/2 // the bowl's lower line, on whole pixels
		ry := (m - u) / 2
		rx := math.Min(ry, (r-l)*0.75)
		bowl := append([]point{{l, u}}, arc(r-rx, u+ry, rx, ry, -90, 90)...)
		lines := [][]point{{{l, u}, {l, d}}, append(bowl, point{l, m})}
		if letter == 'R' {
			lines = append(lines, []point{{l + (r-l)*0.45, m}, {r, d}})
		}
		return lines
	case 'S':
		m := math.Round(h/2-t/2) + t/2
		upper := arc(w/2, (u+m)/2, (r-l)/2, (m-u)/2, -25, -270)
		return [][]point{append(upper, arc(w/2, (m+d)/2, (r-l)/2, (d-m)/2, -90, 155)...)}
	}
	return nil
}

func distance(p, a, b point) float64 {
	dx, dy := b.x-a.x, b.y-a.y
	t := 0.0
	if q := dx*dx + dy*dy; q > 0 {
		t = min(max(((p.x-a.x)*dx+(p.y-a.y)*dy)/q, 0), 1)
	}
	return math.Hypot(p.x-a.x-t*dx, p.y-a.y-t*dy)
}

// The letter's box, at the top left where the logo is empty, the thickness of its lines and the gap
// kept free around it, in 64ths of the picture.
const (
	letterWidth, letterHeight, letterLine, letterGap = 22, 24, 5, 4
)

// The letters of the smallest pictures, pixel by pixel: drawn as lines there, their holes fill up.
var (
	letters5x6 = map[byte][]string{
		'V': {"#...#", "#...#", "#...#", ".#.#.", ".#.#.", "..#.."},
		'P': {"####.", "#...#", "#...#", "####.", "#....", "#...."},
		'S': {".####", "#....", ".###.", "....#", "....#", "####."},
		'R': {"####.", "#...#", "#...#", "####.", "#..#.", "#...#"},
	}
	letters7x8 = map[byte][]string{
		'V': {"##...##", "##...##", "##...##", "##...##", ".##.##.", ".##.##.", "..###..", "...#..."},
		'P': {"######.", "##...##", "##...##", "##...##", "######.", "##.....", "##.....", "##....."},
		'S': {".#####.", "##...##", "##.....", ".#####.", ".....##", ".....##", "##...##", ".#####."},
		'R': {"######.", "##...##", "##...##", "######.", "##.##..", "##..##.", "##...##", "##...##"},
	}
	smallLetters = map[int]map[byte][]string{16: letters5x6, 20: letters7x8, 24: letters7x8}
)

// letterShape returns the distance of a place to |letter| in a picture of |layout| pixels: 0 or less
// on the letter.
func letterShape(letter byte, layout int) func(p point) float64 {
	if rows, ok := smallLetters[layout][letter]; ok {
		return func(p point) float64 {
			nearest := math.Inf(1)
			for y, row := range rows {
				for x, ink := range row {
					if ink == '#' {
						dx := max(float64(x)-p.x, 0, p.x-float64(x+1))
						dy := max(float64(y)-p.y, 0, p.y-float64(y+1))
						nearest = min(nearest, math.Hypot(dx, dy))
					}
				}
			}
			return nearest
		}
	}
	s := float64(layout) / 64
	line := max(1, math.Floor(letterLine*s+0.4))
	if letter == 'V' {
		line *= 1.12 // slanted lines look thinner
	}
	lines := letterLines(letter, math.Round(letterWidth*s), math.Round(letterHeight*s), line)
	return func(p point) float64 {
		nearest := math.Inf(1)
		for _, l := range lines {
			for k := 0; k+1 < len(l); k++ {
				nearest = min(nearest, distance(p, l[k], l[k+1])-line/2)
			}
		}
		return nearest
	}
}

// render draws the logo, and |letter| unless 0, at |size| pixels, laid out on the pixels of a picture
// of |layout| pixels: a picture the system shows smaller is sharp at that size.
func render(size, layout int, logo uint32, letter byte, letterColor uint32) *image.NRGBA {
	const samples = 8
	xs, ys := fit(layout)
	var polygons [][]point
	for _, path := range logoPaths {
		polygon := flatten(path)
		for i, p := range polygon {
			polygon[i] = point{warp(p.x, edgesX, xs), warp(p.y, edgesY, ys)}
		}
		polygons = append(polygons, polygon)
	}
	gap := max(1, math.Round(letterGap*float64(layout)/64))
	toLetter := letterShape(letter, layout)

	out := image.NewNRGBA(image.Rect(0, 0, size, size))
	inLogo, inLetter := make([]int, size*size), make([]int, size*size)
	for j := 0; j < size*samples; j++ {
		y := (float64(j) + 0.5) / samples * float64(layout) / float64(size)
		var crossings []float64
		for _, polygon := range polygons {
			for i, a := range polygon {
				b := polygon[(i+1)%len(polygon)]
				if (a.y <= y) != (b.y <= y) {
					crossings = append(crossings, a.x+(y-a.y)*(b.x-a.x)/(b.y-a.y))
				}
			}
		}
		sort.Float64s(crossings)
		for i := 0; i < size*samples; i++ {
			x := (float64(i) + 0.5) / samples * float64(layout) / float64(size)
			away := math.Inf(1)
			if x < float64(layout)/2 && y < float64(layout)/2 { // the letter and its gap end before
				away = toLetter(point{x, y})
			}
			at := j/samples*size + i/samples
			if away <= 0 {
				inLetter[at]++
			} else if away > gap && sort.SearchFloat64s(crossings, x)%2 == 1 {
				inLogo[at]++
			}
		}
	}
	for at := range inLogo {
		covered := inLogo[at] + inLetter[at]
		if covered == 0 {
			continue
		}
		mix := func(shift uint) uint8 {
			a, b := int(logo>>shift&0xFF), int(letterColor>>shift&0xFF)
			return uint8((a*inLogo[at] + b*inLetter[at] + covered/2) / covered)
		}
		alpha := (covered*255 + samples*samples/2) / (samples * samples)
		out.SetNRGBA(at%size, at/size, color.NRGBA{mix(16), mix(8), mix(0), uint8(alpha)})
	}
	return out
}

// head draws the head of the logo's "i" for the corner picture of the Windows taskbar button, where it
// covers the blue one of the icon under it. Windows 11 puts that picture, 16 units wide, 13 units to the
// right of the left edge of the 24 unit icon and 5 above its top. The head is drawn a little larger, so no
// blue shows around it when Windows rounds the place to another pixel.
func head(size int, fill uint32) *image.NRGBA {
	const samples, grow = 8, 0.4
	var shape []point
	for _, p := range flatten(logoPaths[0]) {
		shape = append(shape, point{p.x*24/64 - 13, p.y*24/64 + 5})
	}
	unit := 16 / float64(size)
	out := image.NewNRGBA(image.Rect(0, 0, size, size))
	for y := range size {
		for x := range size {
			covered := 0
			for i := range samples * samples {
				p := point{
					(float64(x) + (float64(i%samples)+0.5)/samples) * unit,
					(float64(y) + (float64(i/samples)+0.5)/samples) * unit,
				}
				inside, away := false, math.Inf(1)
				for k, a := range shape {
					b := shape[(k+1)%len(shape)]
					if (a.y <= p.y) != (b.y <= p.y) && p.x < a.x+(p.y-a.y)*(b.x-a.x)/(b.y-a.y) {
						inside = !inside
					}
					away = min(away, distance(p, a, b))
				}
				if inside || away <= grow {
					covered++
				}
			}
			if covered > 0 {
				alpha := (covered*255 + samples*samples/2) / (samples * samples)
				out.SetNRGBA(x, y, color.NRGBA{uint8(fill >> 16), uint8(fill >> 8), uint8(fill), uint8(alpha)})
			}
		}
	}
	return out
}

// dot draws the status dot of the Windows taskbar button, where head does not fit, with a white ring that keeps it apart from the
// icon under it and from light and dark bars.
func dot(size int, fill uint32) *image.NRGBA {
	const samples, radius, ringRadius = 8, 4.2 / 16, 5.4 / 16
	out := image.NewNRGBA(image.Rect(0, 0, size, size))
	for y := range size {
		for x := range size {
			inside, ring := 0, 0
			for i := range samples * samples {
				dx := (float64(x)+(float64(i%samples)+0.5)/samples)/float64(size) - 0.5
				dy := (float64(y)+(float64(i/samples)+0.5)/samples)/float64(size) - 0.5
				if away := math.Hypot(dx, dy); away <= radius {
					inside++
				} else if away <= ringRadius {
					ring++
				}
			}
			covered := inside + ring
			if covered == 0 {
				continue
			}
			mix := func(shift uint) uint8 {
				return uint8((int(fill>>shift&0xFF)*inside + 0xFF*ring + covered/2) / covered)
			}
			alpha := (covered*255 + samples*samples/2) / (samples * samples)
			out.SetNRGBA(x, y, color.NRGBA{mix(16), mix(8), mix(0), uint8(alpha)})
		}
	}
	return out
}

func encode(picture image.Image) []byte {
	var out bytes.Buffer
	check((&png.Encoder{CompressionLevel: png.BestCompression}).Encode(&out, picture))
	return out.Bytes()
}

func ico(draw func(size int) image.Image) []byte {
	var head, body bytes.Buffer
	write := func(values any) { check(binary.Write(&head, binary.LittleEndian, values)) }
	write([]uint16{0, 1, uint16(len(icoSizes))})
	for _, size := range icoSizes {
		frame := encode(draw(size))
		write([]uint8{uint8(size), uint8(size), 0, 0}) // 256 is written as 0
		write([]uint16{1, 32})
		write([]uint32{uint32(len(frame)), uint32(6 + 16*len(icoSizes) + body.Len())})
		body.Write(frame)
	}
	return append(head.Bytes(), body.Bytes()...)
}

func check(err error) {
	if err != nil {
		panic(err)
	}
}

func main() {
	images := filepath.Join(os.Args[1], "assets", "images")
	resources := filepath.Join(os.Args[1], "windows", "runner", "resources")
	save := func(folder, name string, data []byte) {
		check(os.WriteFile(filepath.Join(folder, name), data, 0o644))
	}
	icon := func(logo uint32, letter byte, letterColor uint32) func(int) image.Image {
		return func(size int) image.Image { return render(size, size, logo, letter, letterColor) }
	}
	tray := func(name string, logo uint32, letter byte, letterColor uint32) {
		save(images, name+".ico", ico(icon(logo, letter, letterColor)))
		// macOS shows it 18 points wide, 36 pixels on a Retina screen: 144 is 4 times that
		save(images, name+".png", encode(render(144, 36, logo, letter, letterColor)))
	}
	tray("tray_icon", brandDark, 0, 0)
	tray("tray_icon_dark", brand, 0, 0)
	tray("tray_icon_pending", pending, 0, 0)
	tray("tray_icon_failed", failed, 0, 0)
	tray("tray_icon_connected", connected, 0, 0)
	for _, mode := range modes {
		tray("tray_icon_connected_"+mode.file, connected, mode.letter, mode.color)
	}
	save(resources, "app_icon_window.ico", ico(icon(brand, 0, 0)))
	save(resources, "app_icon_connected.ico", ico(icon(connected, 0, 0)))
	save(resources, "app_icon_pending.ico", ico(icon(pending, 0, 0)))
	save(resources, "app_icon_failed.ico", ico(icon(failed, 0, 0)))
	statusDot := func(fill uint32) []byte { return ico(func(size int) image.Image { return dot(size, fill) }) }
	save(resources, "status_dot_connected.ico", statusDot(connected))
	save(resources, "status_dot_pending.ico", statusDot(pending))
	save(resources, "status_dot_failed.ico", statusDot(failed))
	statusHead := func(fill uint32) []byte { return ico(func(size int) image.Image { return head(size, fill) }) }
	save(resources, "status_head_connected.ico", statusHead(connected))
	save(resources, "status_head_pending.ico", statusHead(pending))
	save(resources, "status_head_failed.ico", statusHead(failed))
}
