// KESTREL: a C-compatible wrapper exposing the ImPlot calls used by Odin.
//
// ImPlot is C++: its plot calls are templates, and they take an ImPlotSpec, a struct with constructors, so Odin can't
// call them directly; dear_bindings, which describes ImGui for the generated bindings, doesn't cover ImPlot. This file
// is compiled into the same library as ImGui by build.py, because ImPlot must share ImGui's context. Its Odin side is
// implot/implot.odin. Add a function in both places together.
//
// Points and sizes go out through pointers rather than as returned structs, so nothing depends on how a compiler
// returns a struct.

#include "imgui.h"
#include "implot.h"

extern "C" {

ImPlotContext* KestrelImPlot_CreateContext(void) { return ImPlot::CreateContext(); }
void KestrelImPlot_DestroyContext(ImPlotContext* ctx) { ImPlot::DestroyContext(ctx); }
void KestrelImPlot_ShowDemoWindow(bool* open) { ImPlot::ShowDemoWindow(open); }

// The style every plot is drawn in: a colour by its ImPlotCol, and the sizes the theme sets. Minor grid lines are
// hidden: the design's charts have gridlines at their labelled ticks only.
void KestrelImPlot_SetColour(int col, ImU32 colour) {
    ImPlot::GetStyle().Colors[col] = ImGui::ColorConvertU32ToFloat4(colour);
}
void KestrelImPlot_SetSizes(float plot_padding, float label_padding, float major_tick, float minor_tick) {
    ImPlotStyle& style = ImPlot::GetStyle();
    style.PlotBorderSize = 0;
    style.PlotPadding = ImVec2(plot_padding, plot_padding);
    style.LabelPadding = ImVec2(label_padding, label_padding);
    style.MajorTickLen = ImVec2(major_tick, major_tick);
    style.MinorTickLen = ImVec2(minor_tick, minor_tick);
    style.MinorAlpha = 0;
}

bool KestrelImPlot_BeginPlot(const char* id, float width, float height, int flags) {
    return ImPlot::BeginPlot(id, ImVec2(width, height), flags);
}
void KestrelImPlot_EndPlot(void) { ImPlot::EndPlot(); }
void KestrelImPlot_SetupAxes(const char* x_label, const char* y_label, int x_flags, int y_flags) {
    ImPlot::SetupAxes(x_label, y_label, x_flags, y_flags);
}
// Holds an axis to a range, so the plot isn't panned or zoomed.
void KestrelImPlot_SetupAxisLimits(int axis, double low, double high) {
    ImPlot::SetupAxisLimits(axis, low, high, ImPlotCond_Always);
}
void KestrelImPlot_SetupAxisFormat(int axis, const char* format) { ImPlot::SetupAxisFormat(axis, format); }
// An axis's scale, by its ImPlotScale: linear, or base 10 logarithmic, ticks at decades.
void KestrelImPlot_SetupAxisScale(int axis, int scale) { ImPlot::SetupAxisScale(axis, scale); }
// Ticks at `values` only, each written as its label, as categories are.
void KestrelImPlot_SetupAxisTicks(int axis, const double* values, int count, const char* const* labels) {
    ImPlot::SetupAxisTicks(axis, values, count, labels, false);
}

// Bars centred on `xs`, each `width` wide in plot units, filled, edged in `edge` `weight` pixels wide (0 for none).
void KestrelImPlot_PlotBars(const char* id, const double* xs, const double* ys, int count, double width, ImU32 fill, ImU32 edge, float weight) {
    ImPlotSpec spec;
    spec.FillColor = ImGui::ColorConvertU32ToFloat4(fill);
    spec.LineColor = weight > 0 ? ImGui::ColorConvertU32ToFloat4(edge) : spec.FillColor;
    spec.LineWeight = weight;
    ImPlot::PlotBars(id, xs, ys, count, width, spec);
}
void KestrelImPlot_PlotLine(const char* id, const double* xs, const double* ys, int count, ImU32 colour, float weight) {
    ImPlotSpec spec;
    spec.LineColor = ImGui::ColorConvertU32ToFloat4(colour);
    spec.LineWeight = weight;
    ImPlot::PlotLine(id, xs, ys, count, spec);
}

// Between BeginPlot and EndPlot: where a point of the plot is on screen, the plot area, its draw list, the pointer.
void KestrelImPlot_PlotToPixels(double x, double y, float* out_x, float* out_y) {
    ImVec2 at = ImPlot::PlotToPixels(x, y);
    *out_x = at.x;
    *out_y = at.y;
}
void KestrelImPlot_GetPlotRect(float* x, float* y, float* width, float* height) {
    ImVec2 at = ImPlot::GetPlotPos(), size = ImPlot::GetPlotSize();
    *x = at.x;
    *y = at.y;
    *width = size.x;
    *height = size.y;
}
ImDrawList* KestrelImPlot_GetPlotDrawList(void) { return ImPlot::GetPlotDrawList(); }
void KestrelImPlot_PushPlotClipRect(void) { ImPlot::PushPlotClipRect(); }
void KestrelImPlot_PopPlotClipRect(void) { ImPlot::PopPlotClipRect(); }
bool KestrelImPlot_IsPlotHovered(void) { return ImPlot::IsPlotHovered(); }
void KestrelImPlot_GetPlotMousePos(double* x, double* y) {
    ImPlotPoint at = ImPlot::GetPlotMousePos();
    *x = at.x;
    *y = at.y;
}

}
