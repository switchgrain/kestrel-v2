package main

import "core:fmt"
import "core:os"
import "core:strings"
import im "libs:imgui"
import "kestrel:ui"

parse_settings :: proc(text: string) -> (theme: ui.Theme) {
	rest := text
	for raw in strings.split_lines_iterator(&rest) {
		line := strings.trim_space(raw)
		if line == "" {
			continue
		}
		key, sep, value := strings.partition(line, "=")
		if sep != "" && strings.trim_space(key) == "theme" {
			switch strings.trim_space(value) {
			case "light": theme = .Light
			case "dark": theme = .Dark
			case: message(.Warning, "Skipped unknown theme %s", value)
			}
		} else {
			message(.Warning, "Skipped unknown setting %s", line)
		}
	}
	return
}

// Only used before the first frame. ImGui copies the layout before scratch is reset.
read_settings :: proc(folder, name: string) -> string {
	if folder == "" {
		return ""
	}
	path := fmt.tprintf("%s/%s", folder, name)
	if !os.exists(path) {
		return ""
	}
	file, err := os.open(path)
	if err != nil {
		message(.Warning, "Cannot open %s (%v)", path, err)
		return ""
	}
	defer os.close(file)
	size, size_err := os.file_size(file)
	if size_err != nil || size < 0 || size > 4 * 1024 * 1024 {
		message(.Warning, "Invalid size for %s", path)
		return ""
	}
	// Allocate only the checked count even if another process grows the file.
	data := make([]u8, int(size), context.temp_allocator)
	n, read_err := os.read_full(file, data)
	if read_err != nil || n != len(data) {
		message(.Warning, "Cannot read %s (%v)", path, read_err)
		return ""
	}
	return string(data)
}

save_text :: proc(folder, name, text: string) {
	if folder == "" {
		return
	}
	path := fmt.tprintf("%s/%s", folder, name)
	temp := fmt.tprintf("%s.%d.tmp", path, os.get_pid())
	err := os.write_entire_file(temp, text)
	if err == nil {
		err = os.rename(temp, path)
	}
	if err != nil {
		message(.Warning, "Cannot save %s (%v)", path, err)
	}
}

save_layout :: proc(folder: string) {
	if folder != "" {
		save_text(folder, "layout.ini", string(im.SaveIniSettingsToMemory()))
	}
	im.GetIO().WantSaveIniSettings = false
}
