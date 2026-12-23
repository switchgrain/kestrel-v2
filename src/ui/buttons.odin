package ui

import im "libs:imgui"

tool_button :: proc(icon: Icon, hint: cstring, enabled := true) -> bool {
	at := im.GetCursorScreenPos()
	side := px(SIZE_CONTROL_SM)
	clicked := im.InvisibleButton(ICON_NAMES[icon], {side, side})
	list := im.GetWindowDrawList()
	ink := Colour.Ink_Faint
	if enabled {
		ink = .Ink_Muted
		if im.IsItemActive() || im.IsItemHovered() {
			ground := im.IsItemActive() ? Colour.Bg_Pressed : Colour.Bg_Hover
			im.DrawList_AddRectFilled(list, at, at + side, colour(ground), px(RADIUS_SM))
			ink = .Ink
		}
	}
	draw_icon(list, icon, at + (side - px(SIZE_ICON)) / 2, SIZE_ICON, colour(ink))
	if im.IsItemHovered(im.HoveredFlags_ForTooltip) {
		im.SetTooltip("%s", hint)
	}
	return enabled && clicked
}

segmented_width :: proc(options: []cstring) -> (width: f32) {
	push_text(.Label)
	defer pop_text()
	for label in options {
		width += im.CalcTextSize(label).x + 2 * px(SPACE_2)
	}
	return
}

segmented :: proc(id: cstring, options: []cstring, chosen: ^int, size: f32) -> bool {
	at := im.GetCursorScreenPos()
	height, padding := px(size), px(SPACE_2)
	width, radius := segmented_width(options), px(RADIUS_SM)
	list := im.GetWindowDrawList()
	im.DrawList_AddRectFilled(list, at, at + {width, height}, colour(.Bg_Trough), radius)

	push_text(.Label)
	defer pop_text()
	im.PushID(id)
	defer im.PopID()
	// Apply the click after drawing so only one segment is raised in this frame.
	next := chosen^
	x := at.x
	for label, i in options {
		text := im.CalcTextSize(label)
		box := [2]f32{text.x + 2 * padding, height}
		pos := [2]f32{x, at.y}
		im.SetCursorScreenPos(pos)
		if im.InvisibleButton(label, box) {
			next = i
		}
		if chosen^ == i {
			im.DrawList_AddRectFilled(list, pos + 1, pos + box - 1, colour(.Bg_Raised), radius)
		}
		ink := chosen^ == i || im.IsItemHovered() ? Colour.Ink : Colour.Ink_Muted
		im.DrawList_AddText(list, pos + {padding, (height - text.y) / 2}, colour(ink), label)
		x += box.x
	}
	im.SetCursorScreenPos(at)
	im.Dummy({width, height})
	changed := next != chosen^
	chosen^ = next
	return changed
}
