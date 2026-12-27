// Command emoji_sbix makes the flag font of iOS and macOS (assets/fonts/EmojiApple.ttf) from the
// one every other platform uses (assets/fonts/Emoji.ttf).
//
// Emoji.ttf is a subset of Noto Color Emoji (see assets/fonts/emoji_source.txt) whose flags,
// Iran's as the lion and sun among them, are PNGs in the CBDT/CBLC tables. FreeType (Android,
// Linux, web) and DirectWrite (Windows) draw those; Core Text (iOS, macOS) does not, and Skia
// treats a Core Text font as color only when it has 'sbix'. This moves every CBDT bitmap into
// an 'sbix' strike of the same size, so the same flags are drawn on every platform.
//
// The two are separate files because an 'sbix' image has no place that suits every system: Core
// Text counts its offset from the glyph's box, and on Windows, with 'sbix' in the font, the flags
// sat on the baseline, higher than the text (hiddify-app#3104). So Emoji.ttf must not have 'sbix',
// and EmojiApple.ttf has no CBDT.
//
// It also gives every bitmap glyph a 'glyf' outline of two one-point contours, at the corners of
// its image, as Apple Color Emoji does: Core Text measures a glyph by its outline, and Skia
// (Flutter on iOS and macOS) skips a glyph whose bounds are empty, so with the subset's empty
// 'glyf' the flags took their width and drew nothing. One-point contours fill no pixel.
//
// Usage (run it again after Emoji.ttf is rebuilt with pyftsubset):
//
//	go -C tool/emoji_sbix run . ../../assets/fonts/Emoji.ttf ../../assets/fonts/EmojiApple.ttf
//
// The first file is only read.
package main

import (
	"bytes"
	"encoding/binary"
	"fmt"
	"os"
	"sort"
)

func main() {
	if len(os.Args) != 3 {
		fmt.Fprintln(os.Stderr, "usage: emoji_sbix <Emoji.ttf> <EmojiApple.ttf>")
		os.Exit(2)
	}
	in, err := os.ReadFile(os.Args[1])
	if err != nil {
		fail(err)
	}
	out, n, err := appleFont(in)
	if err != nil {
		fail(err)
	}
	if err := os.WriteFile(os.Args[2], out, 0o644); err != nil {
		fail(err)
	}
	fmt.Printf("%s: sbix with %d PNG glyphs\n", os.Args[2], n)
}

func fail(err error) {
	fmt.Fprintln(os.Stderr, "emoji_sbix:", err)
	os.Exit(1)
}

type table struct {
	tag  string
	data []byte
}

// readTables returns the font's tables in directory order.
func readTables(f []byte) ([]table, error) {
	if len(f) < 12 {
		return nil, fmt.Errorf("not a font")
	}
	if v := binary.BigEndian.Uint32(f); v != 0x00010000 && v != 0x74727565 {
		return nil, fmt.Errorf("not a TrueType font (version %#x)", v)
	}
	n := int(binary.BigEndian.Uint16(f[4:]))
	tables := make([]table, 0, n)
	for i := 0; i < n; i++ {
		r := 12 + 16*i
		if r+16 > len(f) {
			return nil, fmt.Errorf("truncated table directory")
		}
		off := int(binary.BigEndian.Uint32(f[r+8:]))
		length := int(binary.BigEndian.Uint32(f[r+12:]))
		if off+length > len(f) {
			return nil, fmt.Errorf("table %q out of the file", f[r:r+4])
		}
		tables = append(tables, table{string(f[r : r+4]), f[off : off+length]})
	}
	return tables, nil
}

func find(tables []table, tag string) []byte {
	for _, t := range tables {
		if t.tag == tag {
			return t.data
		}
	}
	return nil
}

// glyphPNG is a CBDT bitmap: the PNG and where its top-left corner sits, in pixels of its strike.
type glyphPNG struct {
	bearingX, bearingY int // left and top of the image, from the glyph origin (y up)
	width, height      int
	png                []byte
}

// strike is one CBLC bitmap size and its glyphs' PNGs.
type strike struct {
	ppem   int
	glyphs map[int]glyphPNG
}

// readStrikes reads every PNG of CBLC/CBDT: image formats 17 (small metrics), 18 (big metrics)
// and 19 (metrics in the index), with index formats 1, 2, 3 and 5.
func readStrikes(cblc, cbdt []byte) (strikes []strike, err error) {
	// a truncated or malformed table reads out of its bytes: an error, not a crash
	defer func() {
		if r := recover(); r != nil {
			strikes, err = nil, fmt.Errorf("malformed CBLC/CBDT: %v", r)
		}
	}()
	u8 := func(b []byte, o int) int { return int(b[o]) }
	i8 := func(b []byte, o int) int { return int(int8(b[o])) }
	u16 := func(b []byte, o int) int { return int(binary.BigEndian.Uint16(b[o:])) }
	u32 := func(b []byte, o int) int { return int(binary.BigEndian.Uint32(b[o:])) }
	if len(cblc) < 8 || len(cbdt) < 4 {
		return nil, fmt.Errorf("no CBLC/CBDT")
	}
	for s := 0; s < u32(cblc, 4); s++ {
		bs := 8 + 48*s
		arr, count := u32(cblc, bs), u32(cblc, bs+8)
		st := strike{ppem: u8(cblc, bs+45), glyphs: map[int]glyphPNG{}}
		for t := 0; t < count; t++ {
			e := arr + 8*t
			first, last := u16(cblc, e), u16(cblc, e+2)
			sub := arr + u32(cblc, e+4)
			indexFormat, imageFormat, imageOffset := u16(cblc, sub), u16(cblc, sub+2), u32(cblc, sub+4)
			// big metrics shared by the glyphs of index formats 2 and 5 (with image format 19)
			var shared []byte
			var at func(i int) (int, int, bool) // offset and length in CBDT of the i-th glyph
			var glyphOf func(i int) int
			n := last - first + 1
			glyphOf = func(i int) int { return first + i }
			switch indexFormat {
			case 1:
				at = func(i int) (int, int, bool) {
					o0, o1 := u32(cblc, sub+8+4*i), u32(cblc, sub+8+4*(i+1))
					return imageOffset + o0, o1 - o0, true
				}
			case 3:
				at = func(i int) (int, int, bool) {
					o0, o1 := u16(cblc, sub+8+2*i), u16(cblc, sub+8+2*(i+1))
					return imageOffset + o0, o1 - o0, true
				}
			case 2:
				size := u32(cblc, sub+8)
				shared = cblc[sub+12 : sub+20]
				at = func(i int) (int, int, bool) { return imageOffset + size*i, size, true }
			case 5:
				size := u32(cblc, sub+8)
				shared = cblc[sub+12 : sub+20]
				n = u32(cblc, sub+20)
				glyphOf = func(i int) int { return u16(cblc, sub+24+2*i) }
				at = func(i int) (int, int, bool) { return imageOffset + size*i, size, true }
			default:
				return nil, fmt.Errorf("CBLC index format %d is not supported", indexFormat)
			}
			for i := 0; i < n; i++ {
				off, length, _ := at(i)
				if length == 0 {
					continue
				}
				if off+length > len(cbdt) {
					return nil, fmt.Errorf("glyph %d out of CBDT", glyphOf(i))
				}
				d := cbdt[off : off+length]
				var g glyphPNG
				switch imageFormat {
				case 17: // smallGlyphMetrics: height, width, bearingX, bearingY, advance
					g = glyphPNG{bearingX: i8(d, 2), bearingY: i8(d, 3), width: u8(d, 1), height: u8(d, 0), png: d[9 : 9+u32(d, 5)]}
				case 18: // bigGlyphMetrics: height, width, horiBearingX, horiBearingY, ...
					g = glyphPNG{bearingX: i8(d, 2), bearingY: i8(d, 3), width: u8(d, 1), height: u8(d, 0), png: d[12 : 12+u32(d, 8)]}
				case 19:
					if shared == nil {
						return nil, fmt.Errorf("image format 19 needs metrics in the index")
					}
					g = glyphPNG{bearingX: i8(shared, 2), bearingY: i8(shared, 3), width: u8(shared, 1), height: u8(shared, 0), png: d[4 : 4+u32(d, 0)]}
				default:
					return nil, fmt.Errorf("CBDT image format %d is not a PNG", imageFormat)
				}
				if !bytes.HasPrefix(g.png, []byte("\x89PNG")) {
					return nil, fmt.Errorf("glyph %d is not a PNG", glyphOf(i))
				}
				st.glyphs[glyphOf(i)] = g
			}
		}
		strikes = append(strikes, st)
	}
	return strikes, nil
}

// buildSbix makes an sbix table (version 1, flags: bit 0 set as the spec asks, no outlines drawn)
// with one strike per CBLC strike. originOffset is zero: for a glyph with contours it counts from the
// bottom-left corner of the glyph's box (OpenType spec, 'sbix'), not from the baseline, and buildGlyf
// already puts that corner at the image's. The bearings here too would lower the flag twice.
func buildSbix(strikes []strike, numGlyphs int) []byte {
	var b bytes.Buffer
	w16 := func(v int) { binary.Write(&b, binary.BigEndian, uint16(v)) }
	w32 := func(v int) { binary.Write(&b, binary.BigEndian, uint32(v)) }
	w16(1)
	w16(1)
	w32(len(strikes))
	header := 8 + 4*len(strikes)
	var bodies [][]byte
	pos := header
	for _, st := range strikes {
		w32(pos)
		var s bytes.Buffer
		binary.Write(&s, binary.BigEndian, uint16(st.ppem))
		binary.Write(&s, binary.BigEndian, uint16(72))
		data := 4 + 4*(numGlyphs+1)
		var glyphs bytes.Buffer
		for gid := 0; gid <= numGlyphs; gid++ {
			binary.Write(&s, binary.BigEndian, uint32(data+glyphs.Len()))
			if gid == numGlyphs {
				break
			}
			g, ok := st.glyphs[gid]
			if !ok {
				continue
			}
			binary.Write(&glyphs, binary.BigEndian, int16(0)) // originOffsetX
			binary.Write(&glyphs, binary.BigEndian, int16(0)) // originOffsetY
			glyphs.WriteString("png ")
			glyphs.Write(g.png)
		}
		s.Write(glyphs.Bytes())
		bodies = append(bodies, s.Bytes())
		pos += s.Len()
	}
	for _, body := range bodies {
		b.Write(body)
	}
	return b.Bytes()
}

// appleFont returns the font f with its CBDT/CBLC bitmaps moved to 'sbix', and how many there are.
func appleFont(f []byte) ([]byte, int, error) {
	tables, err := readTables(f)
	if err != nil {
		return nil, 0, err
	}
	maxp := find(tables, "maxp")
	if len(maxp) < 6 {
		return nil, 0, fmt.Errorf("no maxp")
	}
	numGlyphs := int(binary.BigEndian.Uint16(maxp[4:]))
	strikes, err := readStrikes(find(tables, "CBLC"), find(tables, "CBDT"))
	if err != nil {
		return nil, 0, err
	}
	pngs := 0
	for _, st := range strikes {
		pngs += len(st.glyphs)
	}
	head := find(tables, "head")
	if len(head) < 54 {
		return nil, 0, fmt.Errorf("no head")
	}
	head = append([]byte(nil), head...)
	glyf, loca := buildGlyf(strikes, numGlyphs, head)
	kept := tables[:0:0]
	for _, t := range tables {
		switch t.tag {
		case "sbix", "CBDT", "CBLC":
		case "glyf":
			kept = append(kept, table{"glyf", glyf})
		case "loca":
			kept = append(kept, table{"loca", loca})
		case "head":
			kept = append(kept, table{"head", head})
		default:
			kept = append(kept, t)
		}
	}
	kept = append(kept, table{"sbix", buildSbix(strikes, numGlyphs)})
	return writeFont(binary.BigEndian.Uint32(f), kept), pngs, nil
}

// buildGlyf makes a 'glyf' (and its long 'loca') where each bitmap glyph is two one-point contours
// at the bottom-left and top-right corners of its image in the largest strike, in font units; the
// rest stay empty.
// head gets the long loca format and the union of those boxes.
func buildGlyf(strikes []strike, numGlyphs int, head []byte) (glyf, loca []byte) {
	upem := int(binary.BigEndian.Uint16(head[18:]))
	var big *strike
	for i := range strikes {
		if big == nil || strikes[i].ppem > big.ppem {
			big = &strikes[i]
		}
	}
	var g, l bytes.Buffer
	w16 := func(b *bytes.Buffer, v int) { binary.Write(b, binary.BigEndian, int16(v)) }
	units := func(px int) int {
		v := px * upem
		if v < 0 {
			return -((-v + big.ppem/2) / big.ppem)
		}
		return (v + big.ppem/2) / big.ppem
	}
	first := true
	var xMin, yMin, xMax, yMax int
	for gid := 0; gid < numGlyphs; gid++ {
		binary.Write(&l, binary.BigEndian, uint32(g.Len()))
		if big == nil {
			continue
		}
		p, ok := big.glyphs[gid]
		if !ok || p.width == 0 || p.height == 0 {
			continue
		}
		x0, x1 := units(p.bearingX), units(p.bearingX+p.width)
		y0, y1 := units(p.bearingY-p.height), units(p.bearingY)
		w16(&g, 2) // numberOfContours
		w16(&g, x0)
		w16(&g, y0)
		w16(&g, x1)
		w16(&g, y1)
		w16(&g, 0) // endPtsOfContours: one point each
		w16(&g, 1)
		w16(&g, 0)            // instructionLength
		g.Write([]byte{1, 1}) // flags: on curve, 16-bit coordinates
		w16(&g, x0)           // x: first point, then the delta to the second
		w16(&g, x1-x0)
		w16(&g, y0)
		w16(&g, y1-y0)
		if first || x0 < xMin {
			xMin = x0
		}
		if first || y0 < yMin {
			yMin = y0
		}
		if first || x1 > xMax {
			xMax = x1
		}
		if first || y1 > yMax {
			yMax = y1
		}
		first = false
	}
	binary.Write(&l, binary.BigEndian, uint32(g.Len()))
	if !first {
		binary.BigEndian.PutUint16(head[36:], uint16(int16(xMin)))
		binary.BigEndian.PutUint16(head[38:], uint16(int16(yMin)))
		binary.BigEndian.PutUint16(head[40:], uint16(int16(xMax)))
		binary.BigEndian.PutUint16(head[42:], uint16(int16(yMax)))
	}
	binary.BigEndian.PutUint16(head[50:], 1) // indexToLocFormat: long
	return g.Bytes(), l.Bytes()
}

func checksum(b []byte) uint32 {
	var sum uint32
	for i := 0; i < len(b); i += 4 {
		var w [4]byte
		copy(w[:], b[i:])
		sum += binary.BigEndian.Uint32(w[:])
	}
	return sum
}

// writeFont writes a TrueType font (sfnt version as the input's) of tables, sorted by tag,
// 4-byte aligned, with the checksums and head.checkSumAdjustment set.
func writeFont(version uint32, tables []table) []byte {
	sort.Slice(tables, func(i, j int) bool { return tables[i].tag < tables[j].tag })
	n := len(tables)
	search, selector := 1, 0
	for search*2 <= n {
		search *= 2
		selector++
	}
	var dir bytes.Buffer
	w16 := func(v int) { binary.Write(&dir, binary.BigEndian, uint16(v)) }
	w32 := func(v uint32) { binary.Write(&dir, binary.BigEndian, v) }
	w32(version)
	w16(n)
	w16(search * 16)
	w16(selector)
	w16(n*16 - search*16)
	var body bytes.Buffer
	offset := 12 + 16*n
	headAt := -1
	for _, t := range tables {
		data := t.data
		if t.tag == "head" {
			data = append([]byte(nil), data...)
			binary.BigEndian.PutUint32(data[8:], 0)
			headAt = offset + body.Len()
		}
		dir.WriteString(t.tag)
		w32(checksum(data))
		w32(uint32(offset + body.Len()))
		w32(uint32(len(data)))
		body.Write(data)
		for body.Len()%4 != 0 {
			body.WriteByte(0)
		}
	}
	out := append(dir.Bytes(), body.Bytes()...)
	if headAt >= 0 {
		binary.BigEndian.PutUint32(out[headAt+8:], 0xB1B0AFBA-checksum(out))
	}
	return out
}
