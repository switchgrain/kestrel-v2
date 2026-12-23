package main

import "base:runtime"
import im "libs:imgui"
import input "libs:imgui/imgui_impl_sdl3"
import renderer "libs:imgui/imgui_impl_sdlgpu3"
import sdl "vendor:sdl3"
import "kestrel:ui"

failed :: proc(action: string) -> bool {
	message(.Error, "%s: %s", action, sdl.GetError())
	return false
}

create_window :: proc() -> ^sdl.Window {
	display := sdl.GetPrimaryDisplay()
	scale := sdl.GetDisplayContentScale(display)
	if scale <= 0 {
		scale = 1
	}
	width, height := i32(1280 * scale), i32(800 * scale)
	desktop: sdl.Rect
	if sdl.GetDisplayUsableBounds(display, &desktop) {
		width = min(width, desktop.w * 9 / 10)
		height = min(height, desktop.h * 9 / 10)
	}
	return sdl.CreateWindow("Kestrel", width, height, {.HIDDEN, .HIGH_PIXEL_DENSITY, .RESIZABLE, .BORDERLESS})
}

Host :: struct {
	window: ^sdl.Window,
	device: ^sdl.GPUDevice,
	pipeline: ^sdl.GPUGraphicsPipeline,
	theme: ui.Theme,
	areas: Frame_Areas,
	drawing, resize_failed: bool,
	resizes: int,
}

apply_style :: proc(host: ^Host) {
	scale := sdl.GetWindowDisplayScale(host.window)
	if scale <= 0 {
		scale = 1
	}
	ui.apply_theme(host.theme, scale)
	if !sdl.SetWindowMinimumSize(host.window, i32(640 * scale), i32(360 * scale)) {
		message(.Warning, "Cannot set minimum window size: %s", sdl.GetError())
	}
}

desktop :: proc(options: Options, folder: string) -> bool {
	sdl.SetLogOutputFunction(from_sdl, nil)
	defer sdl.SetLogOutputFunction(nil, nil)
	sdl.SetLogPriority(.GPU, .WARN)
	if !sdl.Init({.VIDEO}) {
		return failed("Could not start video")
	}
	defer sdl.Quit()

	host: Host
	window := create_window()
	if window == nil {
		return failed("Could not create the window")
	}
	defer sdl.DestroyWindow(window)
	host.window = window
	if !sdl.SetWindowHitTest(window, hit_test, &host.areas) {
		return failed("Could not enable the title bar")
	}
	if !keep_maximized_to_work_area(window) {
		message(.Warning, "Maximising may cover the taskbar")
	}

	device := sdl.CreateGPUDevice({.SPIRV, .DXBC, .DXIL}, #config(KESTREL_VALIDATE_GPU, ODIN_DEBUG), nil)
	if device == nil {
		return failed("Could not start the GPU")
	}
	defer sdl.DestroyGPUDevice(device)
	host.device = device
	if !sdl.ClaimWindowForGPUDevice(device, window) {
		return failed("Could not claim the window")
	}
	defer sdl.ReleaseWindowFromGPUDevice(device, window)
	message(.Info, "Drawing with SDL's %s backend", sdl.GetGPUDeviceDriver(device))

	if im.CreateContext() == nil {
		message(.Error, "Could not create Dear ImGui context")
		return false
	}
	defer im.DestroyContext()
	io := im.GetIO()
	io.IniFilename = nil
	io.ConfigFlags += {.DockingEnable, .NavEnableKeyboard}
	saved := parse_settings(read_settings(folder, "settings.txt"))
	host.theme = options.theme.? or_else saved
	message(.Info, "Using the %v theme", host.theme)
	if layout := read_settings(folder, "layout.ini"); layout != "" {
		im.LoadIniSettingsFromMemory(cstring(raw_data(layout)), uint(len(layout)))
	}
	if !ui.load_fonts() {
		message(.Error, "Could not load embedded fonts")
		return false
	}
	apply_style(&host)
	if !input.InitForSDLGPU(window) {
		return failed("Could not connect Dear ImGui to SDL")
	}
	defer input.Shutdown()
	// The input backend disables the borderless style Windows uses for snapping.
	if !sdl.SetHint("SDL_BORDERLESS_WINDOWED_STYLE", "1") {
		message(.Warning, "Window snapping may be unavailable")
	}
	format := sdl.GetGPUSwapchainTextureFormat(device, window)
	if format == .INVALID {
		return failed("Missing swapchain format")
	}
	info := renderer.InitInfo{Device = device, ColorTargetFormat = format, MSAASamples = ._1}
	if !renderer.Init(&info) {
		return failed("Could not initialise the ImGui renderer")
	}
	defer renderer.Shutdown()
	host.pipeline = make_pipeline(device, format)
	if host.pipeline == nil {
		return failed("Could not create the shader fixture")
	}
	defer sdl.ReleaseGPUGraphicsPipeline(device, host.pipeline)

	ok := event_loop(&host, folder, options.frames)
	if !sdl.WaitForGPUIdle(device) {
		return failed("Could not finish GPU work")
	}
	if ok {
		save_layout(folder)
		save_text(folder, "settings.txt", host.theme == .Dark ? "theme = dark\n" : "theme = light\n")
	}
	return ok
}

// Windows runs a modal loop during a drag. Only the UI thread may enter ImGui.
// The event loop unregisters the watch before any borrowed resource is destroyed.
on_resize :: proc "c" (data: rawptr, event: ^sdl.Event) -> bool {
	if event.type != .WINDOW_PIXEL_SIZE_CHANGED || !sdl.IsMainThread() {
		return true
	}
	context = runtime.default_context()
	host := (^Host)(data)
	if !host.drawing && !host.resize_failed && event.window.windowID == sdl.GetWindowID(host.window) {
		_, ok := draw_frame(host)
		host.resize_failed = !ok
		host.resizes += 1
	}
	return true
}

event_loop :: proc(host: ^Host, folder: string, limit: int) -> bool {
	watching := sdl.AddEventWatch(on_resize, host)
	if !watching {
		message(.Warning, "Cannot redraw during resize: %s", sdl.GetError())
	}
	defer if watching {
		sdl.RemoveEventWatch(on_resize, host)
	}
	turns, owed := 0, 3
	running := true
	for running && !host.resize_failed && (limit == 0 || turns < limit) {
		defer free_all(context.temp_allocator)
		event: sdl.Event
		pending := sdl.WaitEventTimeout(&event, owed > 0 ? 0 : 100)
		for pending {
			input.ProcessEvent(&event)
			#partial switch event.type {
			case .QUIT, .WINDOW_CLOSE_REQUESTED:
				running = false
			case .WINDOW_DISPLAY_SCALE_CHANGED:
				apply_style(host)
			}
			owed = 3
			pending = sdl.PollEvent(&event)
		}
		if !running || host.resize_failed {
			break
		}
		clicks, ok := draw_frame(host)
		if !ok {
			return false
		}
		if .Theme in clicks {
			host.theme = host.theme == .Dark ? .Light : .Dark
			apply_style(host)
			owed = 3
		}
		if im.GetIO().WantSaveIniSettings {
			save_layout(folder)
		}
		if .Minimize in clicks && !sdl.MinimizeWindow(host.window) {
			message(.Warning, "Cannot minimise: %s", sdl.GetError())
		}
		if .Maximize in clicks {
			maximized := .MAXIMIZED in sdl.GetWindowFlags(host.window)
			if !(maximized ? sdl.RestoreWindow(host.window) : sdl.MaximizeWindow(host.window)) {
				message(.Warning, "Cannot change window size: %s", sdl.GetError())
			}
		}
		if turns == 0 && !sdl.ShowWindow(host.window) {
			return failed("Cannot show the window")
		}
		running = .Close not_in clicks
		owed = max(0, owed - 1)
		turns += 1
	}
	message(.Info, "Left the event loop after %d turns and %d frames drawn while resizing", turns, host.resizes)
	return !host.resize_failed
}
