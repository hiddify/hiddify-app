package main

import (
	"bytes"
	"encoding/binary"
	"math"
	"os"
	"testing"
)

// EmojiApple.ttf is what the tool makes of Emoji.ttf, and only it has 'sbix': with 'sbix' in
// Emoji.ttf, Windows drew the flags higher than the text (hiddify-app#3104).
func TestFontFiles(t *testing.T) {
	font, err := os.ReadFile("../../assets/fonts/Emoji.ttf")
	if err != nil {
		t.Fatal(err)
	}
	apple, err := os.ReadFile("../../assets/fonts/EmojiApple.ttf")
	if err != nil {
		t.Fatal(err)
	}
	out, _, err := appleFont(font)
	if err != nil {
		t.Fatal(err)
	}
	if !bytes.Equal(out, apple) {
		t.Fatal("EmojiApple.ttf is not made from Emoji.ttf: run the tool again")
	}
	has := func(f []byte, tag string) bool {
		tables, err := readTables(f)
		if err != nil {
			t.Fatal(err)
		}
		return find(tables, tag) != nil
	}
	if has(font, "sbix") || !has(font, "CBDT") || !has(font, "CBLC") {
		t.Fatal("Emoji.ttf must have its images in CBDT only")
	}
	if !has(apple, "sbix") || has(apple, "CBDT") || has(apple, "CBLC") {
		t.Fatal("EmojiApple.ttf must have its images in sbix only")
	}
}

// Every CBDT PNG of Emoji.ttf is in the Apple font's sbix, at the same place.
func TestSbixMatchesCBDT(t *testing.T) {
	font, err := os.ReadFile("../../assets/fonts/Emoji.ttf")
	if err != nil {
		t.Fatal(err)
	}
	out, n, err := appleFont(font)
	if err != nil {
		t.Fatal(err)
	}
	if n == 0 {
		t.Fatal("no PNG glyphs")
	}
	if sum := checksum(out); sum != 0xB1B0AFBA {
		t.Fatalf("font checksum %#x", sum)
	}
	tables, err := readTables(out)
	if err != nil {
		t.Fatal(err)
	}
	source, err := readTables(font)
	if err != nil {
		t.Fatal(err)
	}
	strikes, err := readStrikes(find(source, "CBLC"), find(source, "CBDT"))
	if err != nil {
		t.Fatal(err)
	}
	sbix := find(tables, "sbix")
	glyf, loca := find(tables, "glyf"), find(tables, "loca")
	upem := float64(binary.BigEndian.Uint16(find(tables, "head")[18:]))
	numGlyphs := int(binary.BigEndian.Uint16(find(tables, "maxp")[4:]))
	u32 := func(b []byte, o int) int { return int(binary.BigEndian.Uint32(b[o:])) }
	if got := u32(sbix, 4); got != len(strikes) {
		t.Fatalf("%d sbix strikes, %d CBLC strikes", got, len(strikes))
	}
	for s, st := range strikes {
		strikeAt := u32(sbix, 8+4*s)
		if ppem := int(binary.BigEndian.Uint16(sbix[strikeAt:])); ppem != st.ppem {
			t.Fatalf("strike %d: ppem %d, want %d", s, ppem, st.ppem)
		}
		for gid := 0; gid < numGlyphs; gid++ {
			o0 := strikeAt + u32(sbix, strikeAt+4+4*gid)
			o1 := strikeAt + u32(sbix, strikeAt+4+4*(gid+1))
			g, ok := st.glyphs[gid]
			if !ok {
				if o1 != o0 {
					t.Fatalf("glyph %d has sbix data but no CBDT bitmap", gid)
				}
				continue
			}
			d := sbix[o0:o1]
			if string(d[4:8]) != "png " || !bytes.Equal(d[8:], g.png) {
				t.Fatalf("glyph %d: sbix PNG differs from CBDT", gid)
			}
			// Core Text places the image's bottom-left corner at the glyph box's (xMin, yMin) plus originOffset
			box := glyf[u32(loca, 4*gid):]
			i16 := func(b []byte, o int) float64 { return float64(int16(binary.BigEndian.Uint16(b[o:]))) }
			x := i16(box, 2)*float64(st.ppem)/upem + i16(d, 0)
			y := i16(box, 4)*float64(st.ppem)/upem + i16(d, 2)
			if math.Abs(x-float64(g.bearingX)) > 0.5 || math.Abs(y-float64(g.bearingY-g.height)) > 0.5 {
				t.Fatalf("glyph %d: drawn at (%.1f,%.1f), CBDT has it at (%d,%d)", gid, x, y, g.bearingX, g.bearingY-g.height)
			}
		}
	}
}

// Every table but the bitmaps', glyf, loca and head is byte for byte the input's.
func TestOtherTablesKept(t *testing.T) {
	font, err := os.ReadFile("../../assets/fonts/Emoji.ttf")
	if err != nil {
		t.Fatal(err)
	}
	out, _, err := appleFont(font)
	if err != nil {
		t.Fatal(err)
	}
	before, _ := readTables(font)
	after, _ := readTables(out)
	for _, tb := range before {
		if tb.tag == "CBDT" || tb.tag == "CBLC" || tb.tag == "head" || tb.tag == "glyf" || tb.tag == "loca" {
			continue
		}
		if !bytes.Equal(tb.data, find(after, tb.tag)) {
			t.Fatalf("table %s changed", tb.tag)
		}
	}
}

// Every bitmap glyph has an outline whose box is its image's (Core Text's bounds, which Skia needs
// to draw it), and the other glyphs stay empty.
func TestGlyfBoxesMatchBitmaps(t *testing.T) {
	font, err := os.ReadFile("../../assets/fonts/Emoji.ttf")
	if err != nil {
		t.Fatal(err)
	}
	out, _, err := appleFont(font)
	if err != nil {
		t.Fatal(err)
	}
	tables, _ := readTables(out)
	head := find(tables, "head")
	if f := binary.BigEndian.Uint16(head[50:]); f != 1 {
		t.Fatalf("indexToLocFormat %d, want long", f)
	}
	source, _ := readTables(font)
	strikes, _ := readStrikes(find(source, "CBLC"), find(source, "CBDT"))
	big := strikes[0]
	for _, st := range strikes {
		if st.ppem > big.ppem {
			big = st
		}
	}
	glyf, loca := find(tables, "glyf"), find(tables, "loca")
	numGlyphs := int(binary.BigEndian.Uint16(find(tables, "maxp")[4:]))
	i16 := func(b []byte, o int) int { return int(int16(binary.BigEndian.Uint16(b[o:]))) }
	boxes := 0
	for gid := 0; gid < numGlyphs; gid++ {
		o0, o1 := binary.BigEndian.Uint32(loca[4*gid:]), binary.BigEndian.Uint32(loca[4*gid+4:])
		p, ok := big.glyphs[gid]
		if !ok {
			if o1 != o0 {
				t.Fatalf("glyph %d has a glyf entry but no bitmap", gid)
			}
			continue
		}
		g := glyf[o0:o1]
		if len(g) != 26 || i16(g, 0) != 2 || i16(g, 10) != 0 || i16(g, 12) != 1 {
			t.Fatalf("glyph %d: not two one-point contours (%d bytes)", gid, len(g))
		}
		x0, y0, x1, y1 := i16(g, 2), i16(g, 4), i16(g, 6), i16(g, 8)
		if x1 <= x0 || y1 <= y0 {
			t.Fatalf("glyph %d: empty box for a %dx%d image", gid, p.width, p.height)
		}
		// the points are the box's corners
		if i16(g, 18) != x0 || i16(g, 18)+i16(g, 20) != x1 || i16(g, 22) != y0 || i16(g, 22)+i16(g, 24) != y1 {
			t.Fatalf("glyph %d: points are not the box's corners", gid)
		}
		boxes++
	}
	if boxes == 0 {
		t.Fatal("no glyph boxes")
	}
}
