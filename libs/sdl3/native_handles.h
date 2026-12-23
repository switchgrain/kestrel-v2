/* KESTREL: included inside SDL's D3D12 backend. All pointers are borrowed. The caller
 * keeps the SDL device alive and uses the command list only while recording
 * its command buffer, on the thread which acquired it. */
/* SDL_DECLSPEC is empty in backend sources using SDL's dynamic API table.
 * This private Windows export lives outside that table. */
__declspec(dllexport) bool SDLCALL Kestrel_GetD3D12Handles(
    SDL_GPUDevice *device,
    SDL_GPUCommandBuffer *commands,
    void **native_device,
    void **native_queue,
    void **native_commands)
{
    D3D12Renderer *renderer;
    D3D12CommandBuffer *buffer = (D3D12CommandBuffer *)commands;
    if (!device || SDL_strcmp(device->backend, "direct3d12") != 0) {
        return SDL_SetError("GPU timing requires the Direct3D 12 backend");
    }
    if (buffer && (buffer->common.device != device || (device->debug_mode && buffer->common.submitted))) {
        return SDL_SetError("GPU timing requires a recording command buffer from this device");
    }
    renderer = (D3D12Renderer *)device->driverData;
    *native_device = renderer->device;
    *native_queue = renderer->commandQueue;
    *native_commands = buffer ? buffer->graphicsCommandList : NULL;
    return true;
}
