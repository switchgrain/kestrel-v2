package ui

import imgui "libs:imgui"

// Geist and Geist Mono are embedded from assets/fonts. The application does not load system fonts.
//
// Geist has no Greek letters, and Geist Mono lacks some arrows and relations. Each face therefore has fallback
// sources merged behind it, as the design system specifies: Greek (U+0370 to U+03FF) from Noto Sans or Noto Sans
// Mono of the same weight, and arrows and mathematical relations (U+2190 to U+22FF) from Noto Sans Math. The Noto
// files are subsets that contain only those ranges. ImGui takes each character from the first source that has it,
// so Geist's own glyphs always win.
//
// CSS font size sets the em, the reference unit used to scale the font. ImGui with FreeType instead sizes
// the distance between the font's ascender and descender. For Geist this distance is 1.3 em.
// To match CSS 13 px, request 13 * 1.3 = 16.9 from ImGui; requesting 13 would produce a 10 px em.
// Read the ratio from each font file and apply it when selecting a text style.
Face :: enum u8 {
	Sans_Regular, // 400
	Sans_Medium, // 500
	Sans_Semibold, // 600
	Mono_Regular, // 400
	Mono_Medium, // 500
}

@(private)
FACE_FILES := [Face][]u8 {
	.Sans_Regular  = #load("../../assets/fonts/Geist-Regular.ttf"),
	.Sans_Medium   = #load("../../assets/fonts/Geist-Medium.ttf"),
	.Sans_Semibold = #load("../../assets/fonts/Geist-SemiBold.ttf"),
	.Mono_Regular  = #load("../../assets/fonts/GeistMono-Regular.ttf"),
	.Mono_Medium   = #load("../../assets/fonts/GeistMono-Medium.ttf"),
}

// Greek for each face, from Noto Sans or Noto Sans Mono of the same weight.
@(private)
GREEK_FILES := [Face][]u8 {
	.Sans_Regular  = #load("../../assets/fonts/NotoSans-Greek-Regular.ttf"),
	.Sans_Medium   = #load("../../assets/fonts/NotoSans-Greek-Medium.ttf"),
	.Sans_Semibold = #load("../../assets/fonts/NotoSans-Greek-SemiBold.ttf"),
	.Mono_Regular  = #load("../../assets/fonts/NotoSansMono-Greek-Regular.ttf"),
	.Mono_Medium   = #load("../../assets/fonts/NotoSansMono-Greek-Medium.ttf"),
}

// Arrows and mathematical relations for every face. Noto Sans Math has one weight.
@(private)
MATH_FILE := #load("../../assets/fonts/NotoSansMath-Arrows-Regular.ttf")

@(private)
faces: [Face]^imgui.Font

// Ascender-to-descender distance divided by units per em, for each font face.
@(private)
line_per_em: [Face]f32

// Adds the faces to ImGui's font atlas, once, before the first frame. Regular Geist at the body size is the default.
load_fonts :: proc() -> bool {
	io := imgui.GetIO()
	for &data, face in FACE_FILES {
		// The Odin binding has no ImFontConfig constructor, so its defaults are set here. The data is the program's,
		// so the atlas mustn't free it.
		config := imgui.FontConfig {
			FontDataOwnedByAtlas = false,
			GlyphMaxAdvanceX     = max(f32),
			RasterizerMultiply   = 1,
			RasterizerDensity    = 1,
			ExtraSizeScale       = 1,
		}
		line_per_em[face] = font_line_per_em(data)
		faces[face] = imgui.FontAtlas_AddFontFromMemoryTTF(io.Fonts, raw_data(data), i32(len(data)), text_pixels(.Body), &config)
		if faces[face] == nil || !merge_fallback(GREEK_FILES[face], line_per_em[face]) ||
		   !merge_fallback(MATH_FILE, line_per_em[face]) {
			return false
		}
	}
	io.FontDefault = faces[.Sans_Regular]
	return true
}

// Adds `data` as a fallback source of the font added last. ImGui sizes every source by its own ascender-to-
// descender distance, so the fallback is scaled by the ratio of the two faces' line heights in ems: the fallback's
// em then matches the main face's em.
@(private)
merge_fallback :: proc(data: []u8, main_line_per_em: f32) -> bool {
	io := imgui.GetIO()
	config := imgui.FontConfig {
		FontDataOwnedByAtlas = false,
		MergeMode            = true,
		GlyphMaxAdvanceX     = max(f32),
		RasterizerMultiply   = 1,
		RasterizerDensity    = 1,
		ExtraSizeScale       = font_line_per_em(data) / main_line_per_em,
	}
	return imgui.FontAtlas_AddFontFromMemoryTTF(io.Fonts, raw_data(data), i32(len(data)), text_pixels(.Body), &config) != nil
}

// The face a text style is set in.
face_of :: proc(style: Text_Style) -> Face {
	s := TEXT_STYLES[style]
	switch {
	case s.mono && s.weight >= 500:
		return .Mono_Medium
	case s.mono:
		return .Mono_Regular
	case s.weight >= 600:
		return .Sans_Semibold
	case s.weight >= 500:
		return .Sans_Medium
	}
	return .Sans_Regular
}

// Selects the text style until pop_text.
push_text :: proc(style: Text_Style) {
	imgui.PushFontFloat(faces[face_of(style)], text_pixels(style))
}

// Converts a text style's CSS em size to the ascender-to-descender size expected by ImGui.
text_pixels :: proc(style: Text_Style) -> f32 {
	return TEXT_STYLES[style].size * max(line_per_em[face_of(style)], 1)
}

// Reads units per em from the font's head table and ascender/descender metrics from hhea.
// Returns (ascender - descender) / units_per_em, or 1 if the required metrics cannot be read.
font_line_per_em :: proc(font: []u8) -> f32 {
	big_u16 :: proc(data: []u8, at: int) -> u16 {
		return u16(data[at]) << 8 | u16(data[at + 1])
	}
	big_u32 :: proc(data: []u8, at: int) -> u32 {
		return u32(big_u16(data, at)) << 16 | u32(big_u16(data, at + 2))
	}
	if len(font) < 12 {
		return 1
	}
	// The table directory: a 12-byte header, then 16 bytes a table: its tag, checksum, offset and length.
	head, hhea := -1, -1
	tables := int(big_u16(font, 4))
	for i in 0 ..< tables {
		entry := 12 + 16 * i
		if entry + 16 > len(font) {
			return 1
		}
		offset := int(big_u32(font, entry + 8))
		switch string(font[entry:entry + 4]) {
		case "head":
			head = offset
		case "hhea":
			hhea = offset
		}
	}
	if head < 0 || hhea < 0 || head + 20 > len(font) || hhea + 8 > len(font) {
		return 1
	}
	units_per_em := f32(big_u16(font, head + 18))
	ascender := f32(i16(big_u16(font, hhea + 4)))
	descender := f32(i16(big_u16(font, hhea + 6)))
	if units_per_em <= 0 || ascender - descender <= 0 {
		return 1
	}
	return (ascender - descender) / units_per_em
}

pop_text :: proc() {
	imgui.PopFont()
}
