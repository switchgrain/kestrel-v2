package ui

import im "libs:imgui"

// The build flattens SVG curves on a 24 by 24 grid and sizes our scratch buffer.
Line :: struct {
	points: [][2]f32,
	closed, dot, stroked, filled: bool,
}

draw_icon :: proc(list: ^im.DrawList, icon: Icon, at: [2]f32, size: f32, ink: u32, stroke: f32 = 0) {
	unit := px(size) / 24
	width := stroke > 0 ? stroke : (size >= 24 ? 1.5 : 1.75) * unit
	points: [MAX_POINTS]im.Vec2
	for line in LINES[icon] {
		for p, i in line.points {
			points[i] = at + p * unit
		}
		n := i32(len(line.points))
		if line.dot {
			im.DrawList_AddCircleFilled(list, points[0], width / 2, ink)
			continue
		}
		if line.filled {
			im.DrawList_AddConvexPolyFilled(list, &points[0], n, ink)
		}
		if line.stroked {
			flags := line.closed ? im.DrawFlags_Closed : im.DrawFlags_None
			im.DrawList_AddPolyline(list, &points[0], n, ink, width, flags)
			if !line.closed {
				im.DrawList_AddCircleFilled(list, points[0], width / 2, ink)
				im.DrawList_AddCircleFilled(list, points[n-1], width / 2, ink)
			}
		}
	}
}

logo :: proc(size: f32) {
	list := im.GetWindowDrawList()
	at := im.GetCursorScreenPos()
	side := px(size)
	unit := side / 32
	im.DrawList_AddRectFilled(list, at, at + side, colour(.Brand_Blue), LOGO_RADIUS * unit)
	im.DrawList_PushClipRect(list, at + {0, GROUND_TOP * unit}, at + side, true)
	im.DrawList_AddRectFilled(list, at, at + side, colour(.Brand_Sand), LOGO_RADIUS * unit)
	im.DrawList_PopClipRect(list)

	bird: [len(BIRD)]im.Vec2
	for point, i in BIRD {
		bird[i] = at + point * unit
	}
	im.DrawList_AddConcavePolyFilled(list, &bird[0], i32(len(bird)), colour(.Brand_White))
	im.PushFontFloat(faces[.Sans_Semibold], size * 0.8 * line_per_em[.Sans_Semibold])
	defer im.PopFont()
	x := side * 1.375
	im.DrawList_AddText(list, at + {x, (side - im.GetFontSize()) / 2}, colour(.Ink), "Kestrel")
	im.Dummy({x + im.CalcTextSize("Kestrel").x, side})
}
