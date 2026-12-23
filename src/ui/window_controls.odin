package ui

import imgui "libs:imgui"

// The title bar's three window controls (WindowControls).
Window_Button :: enum u8 {
	Minimize,
	Maximize,
	Restore,
	Close,
}

// Draws a title-bar button and returns true when clicked. Buttons have no gap between them.
// Hovering changes the background; the close button uses red. When `active` is false (the window lacks
// focus), the idle icon uses the muted text colour.
//
// At 100% display scale, icons are 10 pixels across with 1-pixel strokes.
window_button :: proc(button: Window_Button, active: bool) -> bool {
	size := [2]f32{px(SIZE_WINDOW_BUTTON), px(SIZE_TITLEBAR)}
	at := imgui.GetCursorScreenPos()
	names := [Window_Button]cstring {
		.Minimize = "minimize",
		.Maximize = "maximize",
		.Restore  = "restore",
		.Close    = "close",
	}
	clicked := imgui.InvisibleButton(names[button], size)
	hovered, held := imgui.IsItemHovered(), imgui.IsItemActive()
	list := imgui.GetWindowDrawList()
	glyph := active ? colour(.Ink) : colour(.Ink_Muted)
	if hovered || held {
		if button == .Close {
			imgui.DrawList_AddRectFilled(list, at, at + size, colour(held ? .Window_Close_Pressed : .Window_Close_Hover))
			glyph = colour(.Window_Close_Glyph)
		} else {
			imgui.DrawList_AddRectFilled(list, at, at + size, colour(held ? .Window_Button_Pressed : .Window_Button_Hover))
			glyph = colour(.Window_Button_Glyph_Hover)
		}
	}
	icons := [Window_Button]Icon {
		.Minimize = .Window_Minimize,
		.Maximize = .Window_Maximize,
		.Restore  = .Window_Restore,
		.Close    = .Window_Close,
	}
	screen := current.scale
	glyph_side := px(SIZE_WINDOW_GLYPH)
	// On whole pixels, so a line a pixel wide stays sharp.
	glyph_at := [2]f32{f32(int(at.x + (size.x - glyph_side) / 2)), f32(int(at.y + (size.y - glyph_side) / 2))}
	draw_icon(list, icons[button], glyph_at, SIZE_WINDOW_GLYPH, glyph, stroke = max(1, f32(int(screen + 0.5))))
	labels := [Window_Button]cstring {
		.Minimize = "Minimise",
		.Maximize = "Maximise",
		.Restore  = "Restore down",
		.Close    = "Close",
	}
	if imgui.IsItemHovered(imgui.HoveredFlags_ForTooltip) {
		imgui.SetTooltip("%s", labels[button])
	}
	return clicked
}
