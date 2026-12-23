package main

import "base:runtime"
import "core:fmt"
import "core:os"
import "core:sync"
import "core:time"
import win "core:sys/windows"
import "core:path/filepath"
import sdl "vendor:sdl3"

Level :: enum {Debug, Info, Warning, Error}

// Only SDL can write from other threads. Install its callback after opening the file
// and remove it after SDL shutdown, before closing the file.
log_file: ^os.File
minimum_level: Level
log_mutex: sync.Mutex

open_log :: proc(folder: string, level: Level) -> bool {
	minimum_level = level
	if folder == "" || os.make_directory_all(folder) != nil || !os.is_dir(folder) {
		return false
	}
	path := fmt.tprintf("%s/kestrel.log", folder)
	if os.is_file(path) {
		if err := os.rename(path, fmt.tprintf("%s/kestrel.previous.log", folder)); err != nil {
			message(.Warning, "Cannot rotate %s (%v)", path, err)
		}
	}
	file, err := os.open(path, {.Write, .Create, .Excl})
	if err != nil {
		path = fmt.tprintf("%s/kestrel.%d.log", folder, os.get_pid())
		file, err = os.open(path, {.Write, .Create, .Excl})
	}
	if err != nil {
		return false
	}
	log_file = file
	return true
}

close_log :: proc() {
	if log_file != nil {
		if err := os.close(log_file); err != nil {
			fmt.eprintln("Log close failed", err)
		}
		log_file = nil
	}
}

message :: proc(level: Level, format: string, args: ..any, location := #caller_location) {
	if level < minimum_level {
		return
	}
	sync.mutex_lock(&log_mutex)
	defer sync.mutex_unlock(&log_mutex)
	// SDL can log from a thread that never resets Odin's scratch allocator.
	text := fmt.aprintf(format, ..args)
	defer delete(text)
	now := time.now()
	y, month, d := time.date(now)
	h, m, s, ns := time.precise_clock(now)
	labels := [Level]string{.Debug = "debug  ", .Info = "info   ", .Warning = "warning", .Error = "error  "}
	line := fmt.aprintf(
		"%04d-%02d-%02d %02d:%02d:%02d.%03dZ %s [%d] %s:%d %s\n",
		y, int(month), d, h, m, s, ns / 1_000_000, labels[level],
		win.GetCurrentThreadId(), filepath.base(location.file_path), location.line, text,
	)
	defer delete(line)
	fmt.eprint(line)
	if log_file != nil {
		if n, err := os.write_string(log_file, line); err != nil || n != len(line) {
			fmt.eprintln("Log write failed", err)
			close_log()
		}
	}
}

from_sdl :: proc "c" (_: rawptr, _: sdl.LogCategory, priority: sdl.LogPriority, text: cstring) {
	context = runtime.default_context()
	level := priority >= .ERROR ? Level.Error : priority >= .WARN ? Level.Warning : Level.Debug
	message(level, "SDL: %s", text)
}
