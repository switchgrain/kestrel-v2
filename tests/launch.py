"""Run only the executable built for this test, always with private settings."""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

exe = Path(sys.argv[1]).resolve()


def run(folder, *args, code=0, driver="invalid"):
    result = subprocess.run(
        [exe, "--settings-folder", folder, *args], timeout=25,
        env={**os.environ, "SDL_GPU_DRIVER": driver}, capture_output=True,
    )
    output = result.stderr.decode("utf-8", errors="replace")
    if result.returncode != code:
        raise RuntimeError(f"{args}, expected {code}, got {result.returncode}\n{output}")
    return output


def check(condition, reason):
    if not condition:
        raise AssertionError(reason)


with tempfile.TemporaryDirectory(dir=exe.parent) as temp:
    folder = Path(temp) / "test 井"
    run(folder, "--theme", "blue", code=2)
    check(not folder.exists(), "Rejected arguments created files")
    run(folder, "--headless", "--frames", "2", "--theme", "light")
    log = folder / "kestrel.log"
    first = log.read_bytes()
    check(b"Running headless" in first and b"Drawing with" not in first, "Headless used video")
    check(not (folder / "settings.txt").exists(), "Headless wrote a theme")
    run(folder, "--headless", "--log-level", "error")
    check(not log.read_bytes(), "Info escaped the log filter")
    check((folder / "kestrel.previous.log").read_bytes() == first, "Rotation lost the log")
    check("without a log" in run(log, "--headless"), "Invalid folder failed silently")
    with log.open("wb") as held:
        held.write(b"previous instance")
        held.flush()
        run(folder, "--headless")
    check(log.read_bytes() == b"previous instance", "Overwrote a running instance's log")
    check(any(b"Running headless" in p.read_bytes() for p in folder.glob("kestrel.[0-9]*.log")), "Missing alternate log")
    print("Headless, argument rejection, Unicode paths, filtering, rotation and fallback passed")

    if "--desktop" in sys.argv:
        check("Could not start the GPU" in run(folder, "--frames", "1", code=1), "Wrong failure")
        check(not (folder / "settings.txt").exists(), "Failure saved settings")
        for backend in ("direct3d12", "vulkan"):
            target = folder / backend
            output = run(target, "--frames", "5", "--theme", "light", "--log-level", "debug", driver=backend)
            check(f"Drawing with SDL's {backend}" in output, output)
            check("Drew a frame" in output and "after 5 turns" in output, output)
            layout = target / "layout.ini"
            original = layout.read_bytes()
            for title in ("Input", "Cases", "Models", "Results", "Properties", "Inspector", "Log", "Jobs", "3D window"):
                check(f"[Window][{title}]".encode() in original, f"Missing pane {title}")
            # Follow Properties' DockId so this also works at other display scales.
            properties = original.split(b"[Window][Properties]", 1)[1].split(b"\n\n", 1)[0]
            dock = re.search(rb"DockId=(0x[0-9A-Fa-f]+)", properties)[1]
            width = re.search(rb"ID=" + dock + rb" [^\n]*?SizeRef=(\d+),", original)
            new_width = str(int(width[1]) - 27).encode()
            changed = original[:width.start(1)] + new_width + original[width.end(1):]
            layout.write_bytes(changed)
            output = run(target, "--frames", "5", driver=backend)
            check("Using the Light theme" in output and "Built the default" not in output, output)
            check(re.search(rb"ID=" + dock + rb" [^\n]*?SizeRef=" + new_width + b",", layout.read_bytes()), "Lost the altered right dock")
            run(target, "--frames", "3", "--theme", "dark", driver=backend)
            check((target / "settings.txt").read_bytes() == b"theme = dark\n", "Override lost")
            print(f"{backend} draw, altered layout, theme restore and override passed")

