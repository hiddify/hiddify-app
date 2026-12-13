package main

import (
	"bytes"
	"encoding/binary"
	"os"
	"testing"
)

// The app's font: every CBDT PNG is in sbix, at the same place, and a second run changes nothing.
func TestSbixMatchesCBDT(t *testing.T) {
	font, err := os.ReadFile("../../assets/fonts/Emoji.ttf")
	if err != nil {
		t.Fatal(err)
	}
	out, n, err := addSbix(font)
	if err != nil {
		t.Fatal(err)
	}
	if n == 0 {
		t.Fatal("no PNG glyphs")
	}
	again, _, err := addSbix(out)
	if err != nil {
		t.Fatal(err)
	}
	if !bytes.Equal(out, again) {
		t.Fatal("a second run changed the font")
	}
	if sum := checksum(out); sum != 0xB1B0AFBA {
		t.Fatalf("font checksum %#x", sum)
	}
	tables, err := readTables(out)
	if err != nil {
		t.Fatal(err)
	}
	strikes, err := readStrikes(find(tables, "CBLC"), find(tables, "CBDT"))
	if err != nil {
		t.Fatal(err)
	}
	sbix := find(tables, "sbix")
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
			x, y := int(int16(binary.BigEndian.Uint16(d))), int(int16(binary.BigEndian.Uint16(d[2:])))
			if x != g.bearingX || y != g.bearingY-g.height {
				t.Fatalf("glyph %d: origin (%d,%d)", gid, x, y)
			}
		}
	}
}

// Every table but sbix is byte for byte the input's.
func TestOtherTablesKept(t *testing.T) {
	font, err := os.ReadFile("../../assets/fonts/Emoji.ttf")
	if err != nil {
		t.Fatal(err)
	}
	out, _, err := addSbix(font)
	if err != nil {
		t.Fatal(err)
	}
	before, _ := readTables(font)
	after, _ := readTables(out)
	for _, tb := range before {
		if tb.tag == "sbix" || tb.tag == "head" {
			continue
		}
		if !bytes.Equal(tb.data, find(after, tb.tag)) {
			t.Fatalf("table %s changed", tb.tag)
		}
	}
}
