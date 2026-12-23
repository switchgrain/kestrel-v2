package ui

import "core:math"
import imgui "libs:imgui"

// Kestrel's two themes: dark, the default, and light.
Theme :: enum u8 {
	Dark,
	Light,
}

Type_Style :: struct {
	mono: bool,
	size: f32,
	weight: int,
}

// The application has one ImGui context. Reapply from the base to avoid scaling twice.
@(private)
current: struct {
	theme: Theme,
	scale: f32,
	base: imgui.Style,
	saved: bool,
}

px :: proc(value: f32) -> f32 {
	return value * current.scale
}

// A colour in the theme in use, as ImGui packs one.
colour :: proc(c: Colour) -> u32 {
	return COLOURS[current.theme][c]
}

// A colour as ImGui's style takes one: red, green, blue and alpha from 0 to 1.
colour_vector :: proc(c: Colour) -> imgui.Vec4 {
	return unpack(colour(c))
}

// `top`, a translucent colour, laid over `under`: what a hover or pressed overlay looks like on a surface.
over :: proc(top, under: u32) -> u32 {
	t, u := unpack(top), unpack(under)
	alpha := t.w + u.w * (1 - t.w)
	if alpha == 0 {
		return 0
	}
	mixed := (t.xyz * t.w + u.xyz * u.w * (1 - t.w)) / alpha
	return pack({mixed.x, mixed.y, mixed.z, alpha})
}

apply_theme :: proc(theme: Theme, scale: f32) {
	style := imgui.GetStyle()
	if !current.saved {
		current.base = style^
		current.saved = true
	}
	current.theme = theme
	current.scale = scale
	style^ = current.base

	// Body text is 13 px to its em; ImGui centres it in a 28 px control by its line.
	style.FontSizeBase = text_pixels(.Body)
	style.WindowPadding = {SPACE_3, SPACE_3}
	style.FramePadding = {SPACE_2, (SIZE_CONTROL - text_pixels(.Body)) / 2}
	style.CellPadding = {SPACE_2, SPACE_1}
	style.ItemSpacing = {SPACE_2, SPACE_1}
	style.ItemInnerSpacing = {SPACE_1, SPACE_1}
	style.IndentSpacing = SPACE_4
	style.ScrollbarSize = 10
	style.GrabMinSize = 10
	style.WindowRounding = 0
	style.ChildRounding = 0
	style.FrameRounding = RADIUS_SM
	style.PopupRounding = RADIUS_MD
	style.GrabRounding = RADIUS_SM
	style.TabRounding = RADIUS_SM
	style.ScrollbarRounding = 5
	style.WindowBorderSize = 1
	style.ChildBorderSize = 1
	style.PopupBorderSize = 1
	style.FrameBorderSize = 1
	style.TabBorderSize = 0
	style.TabBarBorderSize = 1
	style.TabBarOverlineSize = 2
	style.DockingSeparatorSize = 1
	style.WindowMenuButtonPosition = .None
	// Tooltips wait dur-tooltip on hover.
	style.HoverDelayNormal = DUR_TOOLTIP
	imgui.Style_ScaleAllSizes(style, scale)
	style.FontScaleDpi = scale

	c := &style.Colors
	set :: proc(c: ^[imgui.Col.COUNT]imgui.Vec4, slot: imgui.Col, value: u32) {
		c[slot] = unpack(value)
	}
	panel := colour(.Bg_Panel)
	raised := colour(.Bg_Raised)
	set(c, .Text, colour(.Ink))
	set(c, .TextDisabled, colour(.Ink_Faint))
	set(c, .WindowBg, panel)
	set(c, .ChildBg, 0)
	set(c, .PopupBg, raised)
	set(c, .Border, colour(.Line))
	set(c, .BorderShadow, 0)
	set(c, .FrameBg, colour(.Bg_Input))
	set(c, .FrameBgHovered, colour(.Bg_Input))
	set(c, .FrameBgActive, colour(.Bg_Input))
	set(c, .TitleBg, colour(.Bg_App))
	set(c, .TitleBgActive, colour(.Bg_App))
	set(c, .TitleBgCollapsed, colour(.Bg_App))
	set(c, .MenuBarBg, colour(.Bg_App))
	set(c, .ScrollbarBg, colour(.Bg_Trough))
	set(c, .ScrollbarGrab, colour(.Line))
	set(c, .ScrollbarGrabHovered, colour(.Line_Strong))
	set(c, .ScrollbarGrabActive, colour(.Ink_Muted))
	// ImGui draws a radio button's dot and a checkbox's tick in one colour, on the box it fills only for checkboxes; the
	// design system's accent-filled box with a white tick needs a widget of its own, so both stay on the input's background.
	set(c, .CheckMark, colour(.Accent))
	set(c, .CheckboxSelectedBg, colour(.Bg_Input))
	set(c, .SliderGrab, colour(.Accent))
	set(c, .SliderGrabActive, colour(.Accent_Hover))
	set(c, .Button, raised)
	set(c, .ButtonHovered, over(colour(.Bg_Hover), raised))
	set(c, .ButtonActive, over(colour(.Bg_Pressed), raised))
	set(c, .Header, colour(.Bg_Selected))
	set(c, .HeaderHovered, over(colour(.Bg_Hover), panel))
	set(c, .HeaderActive, over(colour(.Bg_Pressed), panel))
	set(c, .Separator, colour(.Line_Subtle))
	set(c, .SeparatorHovered, colour(.Line_Strong))
	set(c, .SeparatorActive, colour(.Accent))
	set(c, .ResizeGrip, 0)
	set(c, .ResizeGripHovered, colour(.Line_Strong))
	set(c, .ResizeGripActive, colour(.Accent))
	set(c, .InputTextCursor, colour(.Ink))
	set(c, .Tab, panel)
	set(c, .TabHovered, over(colour(.Bg_Hover), panel))
	set(c, .TabSelected, panel)
	set(c, .TabSelectedOverline, colour(.Accent))
	set(c, .TabDimmed, panel)
	set(c, .TabDimmedSelected, panel)
	set(c, .TabDimmedSelectedOverline, colour(.Line))
	// ImGui shades where a dragged pane would go with this at 40 % and fills the guide under the pointer at 100 %:
	// accent, so both read in either theme, as DevExpress's blue does.
	set(c, .DockingPreview, colour(.Accent))
	set(c, .DockingEmptyBg, colour(.Bg_Viewport))
	set(c, .PlotLines, colour(.Accent_Text))
	set(c, .PlotLinesHovered, colour(.Select))
	set(c, .PlotHistogram, colour(.Accent))
	set(c, .PlotHistogramHovered, colour(.Select))
	set(c, .TableHeaderBg, panel)
	set(c, .TableBorderStrong, colour(.Line))
	set(c, .TableBorderLight, colour(.Line_Subtle))
	set(c, .TableRowBg, 0)
	set(c, .TableRowBgAlt, 0)
	set(c, .TextLink, colour(.Accent_Text))
	set(c, .TextSelectedBg, colour(.Accent_Soft))
	set(c, .TreeLines, colour(.Line_Subtle))
	set(c, .DragDropTarget, colour(.Focus))
	set(c, .DragDropTargetBg, colour(.Accent_Soft))
	set(c, .UnsavedMarker, colour(.Ink_Muted))
	set(c, .NavCursor, colour(.Focus))
	set(c, .NavWindowingHighlight, colour(.Focus))
	set(c, .NavWindowingDimBg, colour(.Scrim))
	set(c, .ModalWindowDimBg, colour(.Scrim))
}

// A colour as ImGui packs one, alpha in the high byte and red in the low, as four parts from 0 to 1.
@(private)
unpack :: proc(packed: u32) -> imgui.Vec4 {
	return {f32(packed & 0xff), f32(packed >> 8 & 0xff), f32(packed >> 16 & 0xff), f32(packed >> 24)} / 255
}

@(private)
pack :: proc(c: imgui.Vec4) -> u32 {
	byte :: proc(f: f32) -> u32 {
		return u32(math.round(clamp(f, 0, 1) * 255))
	}
	return byte(c.x) | byte(c.y) << 8 | byte(c.z) << 16 | byte(c.w) << 24
}
