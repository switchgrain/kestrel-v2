package main

import win "core:sys/windows"
import sdl "vendor:sdl3"

// The vendor declaration drops the BOOL. Check registration through GetWindowSubclass.
foreign import controls "system:Comctl32.lib"
foreign controls {
	RemoveWindowSubclass :: proc "system" (w: win.HWND, callback: win.SUBCLASSPROC, id: win.UINT_PTR) -> win.BOOL ---
	GetWindowSubclass :: proc "system" (w: win.HWND, callback: win.SUBCLASSPROC, id: win.UINT_PTR, data: ^win.DWORD_PTR) -> win.BOOL ---
}

// Windows can maximise a borderless window over the taskbar while SDL restricts drawing to the work
// area, leaving a black strip. Handle WM_GETMINMAXINFO after SDL and set the maximised bounds to the
// current monitor's work area, which excludes the taskbar.
//
//     ┌──────────── screen ────────────┐
//     │                                │   maximised: the work area, as for any window with a caption
//     │          work area             │
//     ├────────────────────────────────┤
//     │ taskbar                        │   left to Windows, not covered
//     └────────────────────────────────┘
//
// The answer goes in through a subclass of the window's procedure, which Windows calls before SDL's.
keep_maximized_to_work_area :: proc(window: ^sdl.Window) -> bool {
	hwnd := win.HWND(sdl.GetPointerProperty(sdl.GetWindowProperties(window), sdl.PROP_WINDOW_WIN32_HWND_POINTER, nil))
	if hwnd == nil {
		return false
	}
	win.SetWindowSubclass(hwnd, maximized_size, SUBCLASS_ID, 0)
	data: win.DWORD_PTR
	return bool(GetWindowSubclass(hwnd, maximized_size, SUBCLASS_ID, &data))
}

// Names Kestrel's subclass among any others on the window.
@(private)
SUBCLASS_ID :: 0x4b53 // "KS"

@(private)
maximized_size :: proc "system" (
	hwnd: win.HWND,
	message: win.UINT,
	w: win.WPARAM,
	l: win.LPARAM,
	id: win.UINT_PTR,
	data: win.DWORD_PTR,
) -> win.LRESULT {
	if message == win.WM_NCDESTROY {
		RemoveWindowSubclass(hwnd, maximized_size, id)
	}
	result := win.DefSubclassProc(hwnd, message, w, l)
	if message != win.WM_GETMINMAXINFO {
		return result
	}
	monitor := win.MonitorFromWindow(hwnd, .MONITOR_DEFAULTTONEAREST)
	info := win.MONITORINFO {
		cbSize = size_of(win.MONITORINFO),
	}
	if monitor == nil || !win.GetMonitorInfoW(monitor, &info) {
		return result
	}
	// The position is from the screen's own corner, the size the work area's.
	limits := (^win.MINMAXINFO)(uintptr(l))
	work, screen := info.rcWork, info.rcMonitor
	limits.ptMaxPosition = {work.left - screen.left, work.top - screen.top}
	limits.ptMaxSize = {work.right - work.left, work.bottom - work.top}
	return result
}
