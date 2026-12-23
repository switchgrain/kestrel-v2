package main

import "core:fmt"
import "core:os"
import "core:strings"
import "core:strconv"
import im "libs:imgui"
import sdl "vendor:sdl3"
import "kestrel:ui"

VERSION :: "0.0.0"

Options :: struct {
	headless: bool,
	frames: int,
	folder: string,
	level: Level,
	theme: Maybe(ui.Theme),
}

parse_options :: proc(args: []string) -> (options: Options, problem: string) {
	options.level = .Info
	seen: map[string]bool
	defer delete(seen)
	for i := 0; i < len(args); i += 1 {
		key := args[i]
		if seen[key] {
			return {}, fmt.tprintf("%s is given twice", key)
		}
		seen[key] = true
		if key == "--headless" {
			options.headless = true
			continue
		}
		i += 1
		if i >= len(args) || args[i] == "" || strings.has_prefix(args[i], "--") {
			return {}, fmt.tprintf("Expected a value for %s", key)
		}
		value := args[i]
		switch key {
		case "--theme":
			switch value {
			case "light": options.theme = .Light
			case "dark": options.theme = .Dark
			case: return {}, "--theme needs dark or light"
			}
		case "--settings-folder":
			options.folder = value
		case "--log-level":
			switch value {
			case "debug": options.level = .Debug
			case "info": options.level = .Info
			case "warning": options.level = .Warning
			case "error": options.level = .Error
			case: return {}, "Invalid --log-level"
			}
		case "--frames":
			for c in value {
				if c < '0' || c > '9' {
					return {}, "Expected digits for --frames"
				}
			}
			n, ok := strconv.parse_int(value, 10)
			if !ok || n < 1 || n > 1_000_000 {
				return {}, "--frames must be between 1 and 1000000"
			}
			options.frames = n
		case:
			return {}, fmt.tprintf("Unknown argument %s", key)
		}
	}
	return
}

main :: proc() {
	os.exit(run(os.args[1:]))
}

run :: proc(args: []string) -> int {
	options, problem := parse_options(args)
	if problem != "" {
		fmt.eprintln(problem)
		return 2
	}

	// SDL owns the default path until we free it. An override borrows the command line.
	folder := options.folder
	default_path: rawptr
	if folder == "" {
		default_path = sdl.GetPrefPath(nil, "Kestrel Odin")
		if default_path != nil {
			folder = string(cstring(default_path))
		}
	}
	defer sdl.free(default_path)
	if !open_log(folder, options.level) {
		message(.Warning, "Running without a log file or settings in %s", folder)
		folder = ""
	}
	defer close_log()
	version := sdl.GetVersion()
	message(.Info, "Kestrel %s, SDL %d.%d.%d loaded, built against %d.%d.%d, Dear ImGui %s", VERSION,
	        version / 1000000, version / 1000 % 1000, version % 1000,
	        sdl.MAJOR_VERSION, sdl.MINOR_VERSION, sdl.MICRO_VERSION, im.GetVersion())
	if !im.DebugCheckVersionAndDataLayout(im.VERSION, size_of(im.IO), size_of(im.Style),
	    size_of(im.Vec2), size_of(im.Vec4), size_of(im.DrawVert), size_of(im.DrawIdx)) {
		message(.Error, "Dear ImGui does not match its binding")
		return 1
	}
	if options.headless {
		message(.Info, "Running headless, with no window and no GPU. There is nothing to run yet")
		return 0
	}
	return desktop(options, folder) ? 0 : 1
}
