// KESTREL: Odin's side of ImPlot, through the C face in kestrel/kestrel_implot.cpp. ImPlot lives in the same library as
// ImGui and needs ImGui's context to exist before its own is made. Add a procedure here and in the C++ together.
package implot

import imgui "../"

when ODIN_OS == .Windows {
	foreign import lib "../imgui_windows_x64.lib"
} else when ODIN_OS == .Linux {
	foreign import lib "../imgui_linux_x64.a"
} else when ODIN_OS == .Darwin {
	foreign import lib "../imgui_darwin_arm64.a"
}

// ImPlot's own state, made once after ImGui's context.
Context :: struct {}

// ImPlot's colours, in its ImPlotCol order.
Col :: enum i32 {
	FrameBg,
	PlotBg,
	PlotBorder,
	LegendBg,
	LegendBorder,
	LegendText,
	TitleText,
	InlayText,
	AxisText,
	AxisGrid,
	AxisTick,
	AxisBg,
	AxisBgHovered,
	AxisBgActive,
	Selection,
	Crosshairs,
}

// ImPlotFlags.
Flag :: enum i32 {
	NoTitle     = 0,
	NoLegend    = 1,
	NoMouseText = 2,
	NoInputs    = 3,
	NoMenus     = 4,
	NoBoxSelect = 5,
	NoFrame     = 6,
	Equal       = 7,
	Crosshairs  = 8,
}
Flags :: bit_set[Flag;i32]

// ImPlotAxisFlags.
Axis_Flag :: enum i32 {
	NoLabel      = 0,
	NoGridLines  = 1,
	NoTickMarks  = 2,
	NoTickLabels = 3,
	NoInitialFit = 4,
	NoMenus      = 5,
	NoSideSwitch = 6,
	NoHighlight  = 7,
	Opposite     = 8,
	Foreground   = 9,
}
Axis_Flags :: bit_set[Axis_Flag;i32]

// ImPlotScale.
Scale :: enum i32 {
	Linear = 0,
	Time   = 1,
	Log10  = 2,
}

// ImAxis.
Axis :: enum i32 {
	X1 = 0,
	Y1 = 3,
}

@(link_prefix = "KestrelImPlot_")
foreign lib {
	CreateContext :: proc() -> ^Context ---
	DestroyContext :: proc(ctx: ^Context) ---
	// ImPlot's tour of what it can draw. `open` may be nil; if given, the window's close button clears it.
	ShowDemoWindow :: proc(open: ^bool = nil) ---

	// The style every plot is drawn in: a colour in ImGui's packed form, and the sizes the theme sets, in pixels.
	SetColour :: proc(col: Col, colour: u32) ---
	SetSizes :: proc(plot_padding, label_padding, major_tick, minor_tick: f32) ---

	BeginPlot :: proc(id: cstring, width, height: f32, flags: Flags) -> bool ---
	EndPlot :: proc() ---
	SetupAxes :: proc(x_label, y_label: cstring, x_flags, y_flags: Axis_Flags) ---
	// Holds an axis to a range, so the plot isn't panned or zoomed.
	SetupAxisLimits :: proc(axis: Axis, low, high: f64) ---
	SetupAxisFormat :: proc(axis: Axis, format: cstring) ---
	// An axis's scale: linear, or base 10 logarithmic, ticks at decades.
	SetupAxisScale :: proc(axis: Axis, scale: Scale) ---
	// Ticks at `values` only, each written as its label, as categories are.
	SetupAxisTicks :: proc(axis: Axis, values: [^]f64, count: i32, labels: [^]cstring) ---
	// Bars centred on `xs`, each `width` wide in plot units, filled, edged in `edge` `weight` pixels wide (0 for none).
	PlotBars :: proc(id: cstring, xs, ys: [^]f64, count: i32, width: f64, fill, edge: u32, weight: f32) ---
	PlotLine :: proc(id: cstring, xs, ys: [^]f64, count: i32, colour: u32, weight: f32) ---

	// Between BeginPlot and EndPlot.
	PlotToPixels :: proc(x, y: f64, out_x, out_y: ^f32) ---
	GetPlotRect :: proc(x, y, width, height: ^f32) ---
	GetPlotDrawList :: proc() -> ^imgui.DrawList ---
	PushPlotClipRect :: proc() ---
	PopPlotClipRect :: proc() ---
	IsPlotHovered :: proc() -> bool ---
	GetPlotMousePos :: proc(x, y: ^f64) ---
}
