package main

import im "libs:imgui"
import sdl "vendor:sdl3"
import "kestrel:ui"

BAR_FLAGS :: im.WindowFlags_NoDecoration + im.WindowFlags{.NoMove, .NoSavedSettings, .NoDocking, .NoFocusOnAppearing}
Dock :: enum {Left, Lower, Right, Bottom, Document}
Pane :: struct {title: cstring, dock: Dock}
PANES := [?]Pane{
	{"Input", .Left}, {"Cases", .Left}, {"Models", .Lower}, {"Results", .Lower},
	{"Properties", .Right}, {"Inspector", .Right}, {"Log", .Bottom}, {"Jobs", .Bottom},
	{"3D window", .Document},
}

default_layout :: proc(id: im.ID, size: [2]f32) {
	// ImGuiDockNodeFlags_DockSpace is private in this docking binding.
	im.DockBuilderAddNode(id, transmute(im.DockNodeFlags)i32(1 << 10))
	im.DockBuilderSetNodeSize(id, size)
	nodes: [Dock]im.ID
	rest := id
	left := min(ui.px(384), size.x * 0.4)
	right := min(ui.px(300), size.x * 0.32)
	im.DockBuilderSplitNode(rest, .Left, left / size.x, &nodes[.Left], &rest)
	im.DockBuilderSplitNode(rest, .Right, right / (size.x - left), &nodes[.Right], &rest)
	im.DockBuilderSplitNode(rest, .Down, min(ui.px(168) / size.y, 0.45), &nodes[.Bottom], &rest)
	im.DockBuilderSplitNode(nodes[.Left], .Down, 0.5, &nodes[.Lower], &nodes[.Left])
	nodes[.Document] = rest
	for pane in PANES {
		im.DockBuilderDockWindow(pane.title, nodes[pane.dock])
	}
	im.DockBuilderFinish(id)
	message(.Info, "Built the default layout with %d panes", len(PANES))
}

status_bar :: proc() {
	height := ui.px(ui.SIZE_STATUSBAR)
	im.PushStyleVarImVec2(.WindowPadding, {ui.px(ui.SPACE_3), 0})
	im.PushStyleVar(.WindowBorderSize, 0)
	im.PushStyleColorImVec4(.WindowBg, ui.colour_vector(.Bg_App))
	open := im.BeginViewportSideBar("##status bar", im.GetMainViewport(), .Down, height, BAR_FLAGS)
	im.PopStyleColor()
	im.PopStyleVar(2)
	defer im.End()
	if open {
		ui.push_text(.Caption)
		im.SetCursorPosY((height - im.GetFontSize()) / 2)
		im.TextColored(ui.colour_vector(.Ink_Muted), "Ready")
		ui.pop_text()
	}
}

build_interface :: proc(host: ^Host, triangle: ^sdl.GPUViewport) -> Clicks {
	clicks := title_bar(host)
	status_bar()
	viewport := im.GetMainViewport()
	id := im.GetID("Kestrel docks")
	// A saved layout with every pane floating has no dock node.
	if im.DockBuilderGetNode(id) == nil && im.FindWindowSettingsByID(im.cImHashStr(PANES[0].title)) == nil &&
	   viewport.WorkSize.x > 0 && viewport.WorkSize.y > 0 {
		default_layout(id, viewport.WorkSize)
	}
	im.DockSpaceOverViewport(id, viewport)
	for pane in PANES {
		open := im.Begin(pane.title)
		defer im.End()
		if open {
			if pane.dock == .Document {
				sample(host.device, triangle)
			} else {
				im.TextDisabled("%s comes in a later phase.", pane.title)
			}
		}
	}
	return clicks
}

sample :: proc(device: ^sdl.GPUDevice, triangle: ^sdl.GPUViewport) {
	ui.push_text(.Display)
	im.Text("Kestrel " + VERSION)
	ui.pop_text()
	im.Text("Dear ImGui %s, drawn by SDL's %s backend", im.GetVersion(), sdl.GetGPUDeviceDriver(device))
	side := ui.px(96)
	im.Dummy({side, side})
	list := im.GetWindowDrawList()
	low, high := im.GetItemRectMin(), im.GetItemRectMax()
	a, b := im.DrawList_GetClipRectMin(list), im.DrawList_GetClipRectMax(list)
	if low.x >= a.x && low.y >= a.y && high.x <= b.x && high.y <= b.y {
		triangle^ = {low.x, low.y, side, side, 0, 1}
	}

	Sample :: struct {style: ui.Text_Style, text: cstring}
	for row in ([?]Sample{
		{.Title, "Title: Make a property"}, {.Heading, "Heading: Porosity and permeability"},
		{.Body, "Body: φ = 0.25 and k = 150 mD, so Sw ≤ 1 → flow"},
		{.Body_Strong, "Body strong: 113344 active cells"}, {.Label, "Label: Net to gross"},
		{.Caption, "Caption: last saved 10:43"}, {.Overline, "OVERLINE: RESULTS"},
		{.Data, "Data: 455350  6781550  2002.5  0.102347  αβγ → ≤"},
		{.Data_Lg, "Data large: 0.01529"}, {.Code, "Code: grid = ks.grids['NORNE']"},
	}) {
		ui.push_text(row.style)
		im.TextUnformatted(row.text)
		ui.pop_text()
	}
	im.Separator()
	for size in ([?]f32{ui.SIZE_ICON, ui.SIZE_ICON_LG}) {
		pixels := ui.px(size)
		columns := max(1, int(im.GetContentRegionAvail().x / (pixels + im.GetStyle().ItemSpacing.x)))
		for name, icon in ui.ICON_NAMES {
			if int(icon) % columns != 0 {
				im.SameLine()
			}
			at := im.GetCursorScreenPos()
			im.Dummy({pixels, pixels})
			if im.IsItemVisible() {
				ui.draw_icon(list, icon, at, size, ui.colour(.Ink))
				if im.IsItemHovered() {
					im.SetTooltip("%s", name)
				}
			}
		}
		im.Spacing()
	}
}
