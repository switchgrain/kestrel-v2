package main

import im "libs:imgui"
import input "libs:imgui/imgui_impl_sdl3"
import renderer "libs:imgui/imgui_impl_sdlgpu3"
import sdl "vendor:sdl3"
import "kestrel:ui"

// tools/shaders.py checks entry names and the number and space of uniforms on both targets.
make_pipeline :: proc(device: ^sdl.GPUDevice, format: sdl.GPUTextureFormat) -> ^sdl.GPUGraphicsPipeline {
	dx := .DXIL in sdl.GetGPUShaderFormats(device)
	vs := dx ? #load("../../build/fixture_vertex.dxil") : #load("../../build/fixture_vertex.spirv")
	fs := dx ? #load("../../build/fixture_fragment.dxil") : #load("../../build/fixture_fragment.spirv")
	code := sdl.GPUShaderCreateInfo{
		format = dx ? sdl.GPUShaderFormat{.DXIL} : sdl.GPUShaderFormat{.SPIRV},
		stage = .VERTEX, entrypoint = "fixture_vertex",
		code = raw_data(vs), code_size = uint(len(vs)),
	}
	vertex := sdl.CreateGPUShader(device, code)
	if vertex == nil {
		return nil
	}
	defer sdl.ReleaseGPUShader(device, vertex)
	code.stage = .FRAGMENT
	code.entrypoint = "fixture_fragment"
	code.code, code.code_size = raw_data(fs), uint(len(fs))
	code.num_uniform_buffers = 1
	fragment := sdl.CreateGPUShader(device, code)
	if fragment == nil {
		return nil
	}
	defer sdl.ReleaseGPUShader(device, fragment)

	target := sdl.GPUColorTargetDescription{format = format}
	info := sdl.GPUGraphicsPipelineCreateInfo{
		vertex_shader = vertex, fragment_shader = fragment, primitive_type = .TRIANGLELIST,
		target_info = {color_target_descriptions = &target, num_color_targets = 1},
	}
	return sdl.CreateGPUGraphicsPipeline(device, info)
}

// During a native resize SDL can give us the next size after ImGui laid out this frame.
fits_picture :: proc(size, scale: [2]f32, width, height: u32) -> bool {
	pixels := size * scale
	return width > 0 && height > 0 && u32(pixels.x + 0.5) == width && u32(pixels.y + 0.5) == height
}

draw_frame :: proc(host: ^Host) -> (clicks: Clicks, ok: bool) {
	host.drawing = true
	defer host.drawing = false
	renderer.NewFrame()
	input.NewFrame()
	im.NewFrame()
	// The fixture belongs to this frame only, even if SDL has no picture for us.
	triangle: sdl.GPUViewport
	clicks = build_interface(host, &triangle)
	im.Render()

	commands := sdl.AcquireGPUCommandBuffer(host.device)
	if commands == nil {
		return {}, failed("Cannot acquire commands")
	}
	picture: ^sdl.GPUTexture
	width, height: u32
	if !sdl.WaitAndAcquireGPUSwapchainTexture(commands, host.window, &picture, &width, &height) {
		failed("Cannot acquire swapchain texture")
		if !sdl.CancelGPUCommandBuffer(commands) {
			failed("Cannot cancel commands")
		}
		return {}, false
	}
	// Once a picture is acquired, even a failed frame must be submitted.
	if picture != nil {
		draw := im.GetDrawData()
		fits := fits_picture(draw.DisplaySize, draw.FramebufferScale, width, height)
		if fits {
			renderer.PrepareDrawData(draw, commands)
		}
		bg := ui.colour_vector(.Bg_Viewport)
		target := sdl.GPUColorTargetInfo{
			texture = picture, clear_color = {bg.x, bg.y, bg.z, bg.w},
			load_op = .CLEAR, store_op = .STORE,
		}
		pass := sdl.BeginGPURenderPass(commands, &target, 1, nil)
		if pass == nil {
			failed("Cannot begin render pass")
			if !sdl.SubmitGPUCommandBuffer(commands) {
				failed("Cannot submit empty frame")
			}
			return {}, false
		}
		// A stale layout gets a clear only. Never send its viewport or scissor to SDL.
		if fits {
			renderer.RenderDrawData(draw, commands, pass)
			if triangle.w > 0 && triangle.x >= 0 && triangle.y >= 0 &&
			   triangle.x + triangle.w <= f32(width) && triangle.y + triangle.h <= f32(height) {
				sdl.BindGPUGraphicsPipeline(pass, host.pipeline)
				sdl.SetGPUViewport(pass, triangle)
				blue := ui.colour_vector(.Brand_Blue)
				sdl.PushGPUFragmentUniformData(commands, 0, &blue, size_of(blue))
				sdl.DrawGPUPrimitives(pass, 3, 1, 0, 0)
			}
			message(.Debug, "Drew a frame")
		}
		sdl.EndGPURenderPass(pass)
	}
	if !sdl.SubmitGPUCommandBuffer(commands) {
		return {}, failed("Cannot submit frame")
	}
	return clicks, true
}
