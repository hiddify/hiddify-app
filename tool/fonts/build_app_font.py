"""Builds the app's font, assets/fonts/Hiddify-{Regular,Medium,Bold}.ttf.

One font for the text of every language, so a line is as tall in English as in Persian (L23: in
English, profile and proxy names sat apart differently than in Persian, because English used the
system font and Persian used Shabnam, each with its own line box):

- Persian (Arabic script, Persian digits): Shabnam v5.0.1, the "WOL" (without Latin) build.
- Latin, Greek, Cyrillic, punctuation, Latin digits: Roboto v3.016 (unhinted statics).
- Vertical metrics are Shabnam's (ascent 1900, descent 900 at 2048 units): Persian keeps today's
  line height and English gets the same one.
- Shabnam wins where both have a character (space, guillemets, ZWNJ...), so Persian text is drawn
  exactly as before; Roboto draws '!', '.' and ':'.
- Latin digits stay Latin, except in Persian text: 'locl' lookups for the Persian language turn
  0-9 into Persian digits, as the old "FD" (Farsi digits) Shabnam did for the whole app, but not
  in a Latin word ("Hysteria2", "6.2.2.b6"). Flutter passes the text's locale to HarfBuzz, so this
  follows the app's language.
- No hinting, and tables that say so (unhinted): Windows picks its antialiasing by them.

The flags are not in it: they stay in assets/fonts/Emoji.ttf, the theme's fallback font. To FreeType
(Android, Linux, Windows, web) a font with color bitmaps (CBDT) is a bitmap font, and it then draws
none of the outline letters next to the flags. Emoji.ttf's line box (its bitmap strike's) fits in
this font's, so a flag never makes a line taller.

Run it with fontTools (tool/fonts/build_app_font.sh does all the steps):

    python3 tool/fonts/build_app_font.py <shabnam-font-v5.0.1 dir> <Roboto_v3.016 dir> assets/fonts
"""

import copy
import os
import sys
import tempfile
import unicodedata

from fontTools import subset
from fontTools.merge import Merger
from fontTools.otlLib import builder as otl
from fontTools.ttLib import TTFont, newTable
from fontTools.ttLib.tables import otTables as ot

FAMILY = "Hiddify"

# (style, weight class, Shabnam file, Roboto file)
WEIGHTS = [
    ("Regular", 400, "Without-Latin/Shabnam-WOL.ttf", "unhinted/static/Roboto-Regular.ttf"),
    ("Medium", 500, "Without-Latin/Shabnam-Medium-WOL.ttf", "unhinted/static/Roboto-Medium.ttf"),
    ("Bold", 700, "Without-Latin/Shabnam-Bold-WOL.ttf", "unhinted/static/Roboto-Bold.ttf"),
]

HINTING = ["fpgm", "prep", "cvt ", "gasp", "hdmx", "LTSH", "VDMX"]
# characters both have that Roboto draws: '!', '.' and ':' are far more often in Latin text (domains,
# versions, addresses) than in Persian; the rest (space, guillemets, ZWNJ...) stay Shabnam's
ROBOTO_WINS = [0x21, 0x2E, 0x3A]
PERSIAN_DIGITS = {name: "uni06F%d" % i for i, name in enumerate(
    ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"])}
# Roboto's alternate figures (tabular, proportional, old-style), which its figure features give
DIGIT_VARIANTS = [".tnum", ".pnum", ".onum", ".lnum"]
# what joins the parts of a Latin word: "6.2.2.b6", "VLESS-443", "2001:db8::1"
WORD_JOINERS = "-_.:"


def drop(font, tags):
    for tag in tags:
        if tag in font:
            del font[tag]


def shabnam(path, out):
    """Shabnam without hinting (it cannot be merged) and without the characters Roboto draws."""
    font = TTFont(path)
    drop(font, HINTING + ["MATH", "FFTM", "kern", "DSIG"])
    for name in font.getGlyphOrder():
        font["glyf"][name].removeHinting()
    for table in font["cmap"].tables:
        for code in ROBOTO_WINS:
            table.cmap.pop(code, None)
    font.save(out)
    return set(font.getBestCmap())


def roboto(path, out, taken):
    """Roboto without the characters Shabnam has, so those stay Shabnam's."""
    font = TTFont(path)
    options = subset.Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.name_languages = ["*"]
    options.glyph_names = True
    options.notdef_outline = True
    options.hinting = False
    options.drop_tables += ["kern", "DSIG", "STAT", "FFTM", "GDEF"]
    sub = subset.Subsetter(options)
    sub.populate(unicodes=sorted(set(font.getBestCmap()) - taken))
    sub.subset(font)
    for name in PERSIAN_DIGITS:
        if name not in font.getGlyphOrder():
            sys.exit("Roboto has no glyph %r" % name)
    font.save(out)


def lang_sys(script, tag):
    """The script's language system for tag, made from its default one when it has none."""
    for record in script.LangSysRecord:
        if record.LangSysTag == tag:
            return record.LangSys
    record = ot.LangSysRecord()
    record.LangSysTag = tag
    record.LangSys = copy.deepcopy(script.DefaultLangSys)
    script.LangSysRecord.append(record)
    script.LangSysRecord.sort(key=lambda r: r.LangSysTag)
    script.LangSysCount = len(script.LangSysRecord)
    return record.LangSys


def word_letters(font):
    """The glyphs a letter that is not Persian (Latin, Greek, Cyrillic) may be drawn with."""
    letters = {
        glyph
        for code, glyph in font.getBestCmap().items()
        if unicodedata.category(chr(code)).startswith("L") and unicodedata.bidirectional(chr(code)) == "L"
    }
    # and what the font's features make of them before 'locl' runs: ligatures ("fi"), small capitals...
    while True:
        found = set(letters)
        for lookup in font["GSUB"].table.LookupList.Lookup:
            for sub in lookup.SubTable:
                sub = getattr(sub, "ExtSubTable", sub)
                if sub.LookupType == 1:
                    found.update(out for glyph, out in sub.mapping.items() if glyph in letters)
                elif sub.LookupType == 3:
                    found.update(out for glyph, outs in sub.alternates.items() if glyph in letters for out in outs)
                elif sub.LookupType == 4:
                    found.update(lig.LigGlyph for glyph, ligs in sub.ligatures.items() if glyph in letters for lig in ligs)
        if found == letters:
            return letters
        letters = found


def add_glyph_copy(font, glyph, copy_name):
    """copy_name, drawn as glyph; it has no character."""
    font.setGlyphOrder(font.getGlyphOrder() + [copy_name])
    font["glyf"].glyphs[copy_name] = copy.deepcopy(font["glyf"][glyph])
    font["glyf"].glyphOrder = font.getGlyphOrder()
    font["hmtx"][copy_name] = font["hmtx"][glyph]


def add_persian_digits(font):
    """'locl' for the Persian language: Latin digits become Persian ones, in every script, except
    those of a Latin word ("Hysteria2", "3x-ui", "6.2.2.b6"): mixed, "Hysteria۲" reads as a typo.

    A lookup sees a fixed number of glyphs around a digit, but a word is of any length, so the digits
    of a word are marked one from the other: first forward from a letter before them, then backward
    from a letter after them. A marked digit is a copy of the digit's glyph; the last lookup turns
    the marked ones back and all the others into Persian digits."""
    gsub = font["GSUB"].table
    glyphs = set(font.getGlyphOrder())
    if not all(persian in glyphs for persian in PERSIAN_DIGITS.values()):
        sys.exit("Shabnam has no Persian digits")
    # Roboto's figure lookups (tnum, pnum, onum, lnum) come before this one, so a digit may already
    # be one of its variants here: 'tabularFigures' turns six and eight into six.tnum and
    # eight.tnum, which stayed Latin in Persian text. Every variant becomes the Persian digit too.
    digits = {
        variant: persian
        for latin, persian in PERSIAN_DIGITS.items()
        for variant in [latin] + [latin + suffix for suffix in DIGIT_VARIANTS]
        if variant in glyphs
    }
    letters = word_letters(font)
    joiners = {font.getBestCmap()[ord(char)] for char in WORD_JOINERS}
    marked = {digit: digit + ".word" for digit in digits}
    for digit, mark in marked.items():
        add_glyph_copy(font, digit, mark)

    word = letters | set(marked.values())
    first = len(gsub.LookupList.Lookup)

    mark = otl.SingleSubstBuilder(font, None)
    mark.mapping = marked
    mark.lookup_index = first  # only used by the next one

    # "::" of an IPv6 address: up to two joiners between the parts
    between = [[], [joiners], [joiners, joiners]]
    forward = otl.ChainContextSubstBuilder(font, None)
    backward = otl.ReverseChainSingleSubstBuilder(font, None)
    for joined in between:
        forward.rules.append(otl.ChainContextualRule([word] + joined, [set(digits)], [], [[mark]]))
        backward.rules.append(([], joined + [word], marked))

    last = otl.SingleSubstBuilder(font, None)
    last.mapping = {**digits, **{mark: digit for digit, mark in marked.items()}}

    gsub.LookupList.Lookup.extend(lookup.build() for lookup in [mark, forward, backward, last])
    gsub.LookupList.LookupCount = len(gsub.LookupList.Lookup)

    feature = ot.Feature()
    feature.FeatureParams = None
    feature.LookupListIndex = [first + 1, first + 2, first + 3]
    feature.LookupCount = len(feature.LookupListIndex)
    record = ot.FeatureRecord()
    record.FeatureTag = "locl"
    record.Feature = feature
    gsub.FeatureList.FeatureRecord.append(record)
    gsub.FeatureList.FeatureCount = len(gsub.FeatureList.FeatureRecord)
    index = gsub.FeatureList.FeatureCount - 1

    for script in gsub.ScriptList.ScriptRecord:
        if script.Script.DefaultLangSys is None:
            continue
        persian = lang_sys(script.Script, "FAR ")
        persian.FeatureIndex.append(index)
        persian.FeatureCount = len(persian.FeatureIndex)


def unhinted(font):
    """The tables of a font without hinting. On Windows, Skia draws a font that has instructions
    ('maxp') and no 'gasp' without vertical antialiasing below 20 px, as old fonts made for GDI
    need: the merge keeps Shabnam's 'maxp' and has no 'gasp', so all small text was jagged (L95).
    'gasp' asks for symmetric smoothing at every size, as Shabnam's own does."""
    maxp = font["maxp"]
    maxp.maxSizeOfInstructions = maxp.maxFunctionDefs = maxp.maxInstructionDefs = 0
    maxp.maxStorage = maxp.maxStackElements = maxp.maxTwilightPoints = 0
    maxp.maxZones = 1
    gasp = font["gasp"] = newTable("gasp")
    gasp.version = 1
    gasp.gaspRange = {0xFFFF: 0x000F}  # grid-fit, gray, symmetric grid-fit, symmetric smoothing


def metrics(font, base):
    """Shabnam's line box for the whole font."""
    for table, fields in {
        "hhea": ["ascent", "descent", "lineGap"],
        "OS/2": ["sTypoAscender", "sTypoDescender", "sTypoLineGap", "usWinAscent", "usWinDescent"],
    }.items():
        for field in fields:
            setattr(font[table], field, getattr(base[table], field))
    font["OS/2"].fsSelection |= 1 << 7  # USE_TYPO_METRICS


def name(font, style, weight):
    full = FAMILY if style == "Regular" else "%s %s" % (FAMILY, style)
    ps = "%s-%s" % (FAMILY, style)
    legacy_family, legacy_style = (FAMILY, style) if style in ("Regular", "Bold") else (full, "Regular")
    table = font["name"]
    table.names = []
    for name_id, value in {
        0: "Shabnam: Saber Rastikerdar; Copyright (c) 2003 Bitstream, Inc. (Bitstream Vera, DejaVu). "
        "Roboto: Copyright 2011 The Roboto Project Authors.",
        1: legacy_family,
        2: legacy_style,
        3: "%s;1.0" % ps,
        4: full,
        5: "Version 1.0",
        6: ps,
        13: "A merge of Shabnam v5.0.1 (SIL Open Font License 1.1 and the Bitstream Vera license) "
        "and Roboto v3.016 (SIL Open Font License 1.1), built by tool/fonts/build_app_font.py in "
        "hiddify-app.",
        16: FAMILY,
        17: style,
    }.items():
        table.setName(value, name_id, 3, 1, 0x409)
        table.setName(value, name_id, 1, 0, 0)

    os2 = font["OS/2"]
    os2.usWeightClass = weight
    os2.fsSelection &= ~(1 | 1 << 5 | 1 << 6)  # italic, bold, regular
    os2.fsSelection |= 1 << 5 if style == "Bold" else 1 << 6
    font["head"].macStyle = 1 if style == "Bold" else 0


def build(shabnam_dir, roboto_dir, out_dir):
    for style, weight, shabnam_file, roboto_file in WEIGHTS:
        with tempfile.TemporaryDirectory() as tmp:
            parts = [os.path.join(tmp, "shabnam.ttf"), os.path.join(tmp, "roboto.ttf")]
            taken = shabnam(os.path.join(shabnam_dir, shabnam_file), parts[0])
            roboto(os.path.join(roboto_dir, roboto_file), parts[1], taken)

            merged = Merger().merge(parts)
            add_persian_digits(merged)
            metrics(merged, TTFont(parts[0]))
            unhinted(merged)
            name(merged, style, weight)

            out = os.path.join(out_dir, "%s-%s.ttf" % (FAMILY, style))
            merged.save(out)
            print("%s: %d glyphs" % (out, len(merged.getGlyphOrder())))


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit("usage: build_app_font.py <shabnam dir> <roboto dir> <out dir>")
    build(*sys.argv[1:])
