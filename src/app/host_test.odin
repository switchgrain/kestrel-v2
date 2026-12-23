package main

import "base:intrinsics"
import "core:testing"
import im "libs:imgui"
import "kestrel:ui"

@(test)
arguments :: proc(t: ^testing.T) {
	options, problem := parse_options({"--headless", "--frames", "0003", "--theme", "light",
	                                   "--settings-folder", "井", "--log-level", "warning"})
	testing.expect(t, problem == "" && options.frames == 3 && options.headless)
	testing.expect(t, options.level == .Warning && options.folder == "井" && options.theme == ui.Theme.Light)
	for bad in ([]string{"", "1_0", "-1", "+3", "12x", "0", "1000001", "18446744073709551617"}) {
		_, err := parse_options({"--frames", bad})
		testing.expect(t, err != "")
	}
	for args in ([][]string{
		{"--headless", "--headless"}, {"--theme", "light", "--theme", "dark"},
		{"--settings-folder", "--frames"}, {"--theme"}, {"--log-level", "all"}, {"--bogus"},
	}) {
		_, err := parse_options(args)
		testing.expect(t, err != "")
	}
}

@(test)
settings :: proc(t: ^testing.T) {
	testing.expect(t, parse_settings("") == .Dark)
	testing.expect(t, parse_settings("theme = Light") == .Dark)
	testing.expect(t, parse_settings("bad line\r\n theme\t= light \r\n") == .Light)
	testing.expect(t, parse_settings("theme=light\ntheme = dark") == .Dark)
}

@(test)
frame_edges :: proc(t: ^testing.T) {
	areas := Frame_Areas{height = 36, border = 6, count = 1}
	areas.buttons[0] = {{80, 0}, {100, 36}}
	testing.expect(t, frame_hit(&areas, 0, 0, 100, 80) == .RESIZE_TOPLEFT)
	testing.expect(t, frame_hit(&areas, 99, 79, 100, 80) == .RESIZE_BOTTOMRIGHT)
	testing.expect(t, frame_hit(&areas, 79, 6, 100, 80) == .DRAGGABLE)
	testing.expect(t, frame_hit(&areas, 80, 6, 100, 80) == .NORMAL)
	testing.expect(t, frame_hit(&areas, 50, 36, 100, 80) == .NORMAL)
	areas.maximized = true
	testing.expect(t, frame_hit(&areas, 0, 0, 100, 80) == .DRAGGABLE)
	testing.expect(t, frame_hit(&areas, 99, 0, 100, 80) == .NORMAL)
}

@(test)
style_and_fonts :: proc(t: ^testing.T) {
	im.CreateContext()
	defer im.DestroyContext()
	testing.expect(t, ui.load_fonts())
	testing.expect(t, ui.face_of(.Code) == .Mono_Regular)
	testing.expect(t, ui.face_of(.Display) == .Sans_Semibold)
	testing.expect(t, ui.text_pixels(.Body) > 13)
	ui.apply_theme(.Dark, 1)
	dark := ui.colour(.Bg_App)
	padding := im.GetStyle().WindowPadding
	ui.apply_theme(.Light, 2)
	testing.expect(t, ui.colour(.Bg_App) != dark)
	testing.expect(t, im.GetStyle().WindowPadding == padding * 2)
	ui.apply_theme(.Dark, 1)
	testing.expect(t, im.GetStyle().WindowPadding == padding)
	testing.expect(t, ui.colour(.Bg_App) == dark)
	testing.expect(t, ui.font_line_per_em({0, 1, 2}) == 1)
}

// The compiler already provides checked multiplication. Record which way its flag reads.
@(test)
checked_sizes :: proc(t: ^testing.T) {
	count, overflow := intrinsics.overflow_mul(i64(10000), i64(10000))
	testing.expect(t, !overflow && count == 100_000_000)
	_, too_large := intrinsics.overflow_mul(max(i64), i64(2))
	testing.expect(t, too_large)
}

@(test)
resize_during_acquire :: proc(t: ^testing.T) {
	testing.expect(t, fits_picture({800, 600}, {1, 1}, 800, 600))
	testing.expect(t, fits_picture({800, 600}, {1.5, 1.5}, 1200, 900))
	testing.expect(t, !fits_picture({800, 600}, {1, 1}, 799, 600))
	testing.expect(t, !fits_picture({800, 600}, {1, 1}, 800, 601))
	testing.expect(t, !fits_picture({0, 0}, {1, 1}, 0, 0))
}
