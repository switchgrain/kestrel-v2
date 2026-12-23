package main

import "base:runtime"
import im "libs:imgui"
import sdl "vendor:sdl3"
import "kestrel:ui"

Clicks :: bit_set[enum {Minimize, Maximize, Close, Theme}]
Rectangle :: struct {low, high: [2]f32}

// SDL asks between frames. Store only coordinates, never pointers into ImGui.
Frame_Areas :: struct {
	height, border: f32,
	maximized: bool,
	buttons: [11]Rectangle,
	count: int,
}

keep_button :: proc(areas: ^Frame_Areas) {
	areas.buttons[areas.count] = {im.GetItemRectMin(), im.GetItemRectMax()}
	areas.count += 1
}

hit_test :: proc "c" (window: ^sdl.Window, point: ^sdl.Point, data: rawptr) -> sdl.HitTestResult {
	context = runtime.default_context()
	w, h: i32
	if !sdl.GetWindowSizeInPixels(window, &w, &h) {
		return .NORMAL
	}
	return frame_hit((^Frame_Areas)(data), f32(point.x), f32(point.y), f32(w), f32(h))
}

frame_hit :: proc(areas: ^Frame_Areas, x, y, w, h: f32) -> sdl.HitTestResult {
	if !areas.maximized {
		b := areas.border
		left, right := x < b, x >= w - b
		top, bottom := y < b, y >= h - b
		switch {
		case top && left: return .RESIZE_TOPLEFT
		case top && right: return .RESIZE_TOPRIGHT
		case bottom && left: return .RESIZE_BOTTOMLEFT
		case bottom && right: return .RESIZE_BOTTOMRIGHT
		case top: return .RESIZE_TOP
		case bottom: return .RESIZE_BOTTOM
		case left: return .RESIZE_LEFT
		case right: return .RESIZE_RIGHT
		}
	}
	if y >= areas.height {
		return .NORMAL
	}
	for r in areas.buttons[:areas.count] {
		if x >= r.low.x && y >= r.low.y && x < r.high.x && y < r.high.y {
			return .NORMAL
		}
	}
	return .DRAGGABLE
}

title_bar :: proc(host: ^Host) -> (clicks: Clicks) {
	viewport := im.GetMainViewport()
	flags := sdl.GetWindowFlags(host.window)
	focused := .INPUT_FOCUS in flags
	height := ui.px(ui.SIZE_TITLEBAR)
	areas := &host.areas
	areas^ = {height = height, border = ui.px(6), maximized = .MAXIMIZED in flags}
	im.PushStyleVarImVec2(.WindowPadding, {})
	im.PushStyleVar(.WindowBorderSize, 0)
	im.PushStyleVarImVec2(.ItemSpacing, {})
	im.PushStyleColorImVec4(.WindowBg, ui.colour_vector(.Bg_App))
	open := im.BeginViewportSideBar("##title bar", viewport, .Up, height, BAR_FLAGS)
	im.PopStyleColor()
	im.PopStyleVar(3)
	defer im.End()
	if !open {
		return
	}

	origin := im.GetCursorScreenPos()
	gap := ui.px(ui.SPACE_2)
	side := ui.px(ui.SIZE_CONTROL_SM)
	top := origin.y + (height - side) / 2
	im.SetCursorScreenPos(origin + {ui.px(ui.SPACE_3), (height - ui.px(18)) / 2})
	ui.logo(18)
	x := im.GetItemRectMax().x + 2 * gap
	Quick :: struct {icon: ui.Icon, hint: cstring, gap: f32}
	for button in ([?]Quick{
		{.Save, "Save", 0}, {.Undo, "Undo", ui.SPACE_0}, {.Redo, "Redo", ui.SPACE_0},
		{.External, "Show the project in its folder", ui.SPACE_2}, {.Copy, "Copy the project's path", ui.SPACE_0},
	}) {
		x += ui.px(button.gap)
		im.SetCursorScreenPos({x, top})
		ui.tool_button(button.icon, button.hint, false)
		keep_button(areas)
		x += side
	}

	right := origin.x + viewport.Size.x - 3 * ui.px(ui.SIZE_WINDOW_BUTTON)
	im.SetCursorScreenPos({right, origin.y})
	if ui.window_button(.Minimize, focused) {
		clicks += {.Minimize}
	}
	keep_button(areas)
	im.SameLine(0, 0)
	if ui.window_button(areas.maximized ? .Restore : .Maximize, focused) {
		clicks += {.Maximize}
	}
	keep_button(areas)
	im.SameLine(0, 0)
	if ui.window_button(.Close, focused) {
		clicks += {.Close}
	}
	keep_button(areas)
	right -= gap + side
	im.SetCursorScreenPos({right, top})
	dark := host.theme == .Dark
	if ui.tool_button(dark ? .Sun : .Moon, dark ? "Light theme" : "Dark theme") {
		clicks += {.Theme}
	}
	keep_button(areas)

	// The units have no model yet. Keep SI selected until that milestone.
	units := [?]cstring{"SI", "Field", "Metric"}
	selected := 0
	right -= gap + ui.segmented_width(units[:])
	im.SetCursorScreenPos({right, top})
	ui.segmented("units", units[:], &selected, ui.SIZE_CONTROL_SM)
	keep_button(areas)
	right -= gap + side
	im.SetCursorScreenPos({right, top})
	ui.tool_button(.Command, "Find a command, object or setting", false)
	keep_button(areas)

	ui.push_text(.Label)
	defer ui.pop_text()
	if x + 2 * gap + im.CalcTextSize("No project").x <= right {
		pos := [2]f32{x + gap, origin.y + (height - im.GetFontSize()) / 2}
		im.DrawList_AddText(im.GetWindowDrawList(), pos, ui.colour(.Ink_Muted), "No project")
	}
	return
}
