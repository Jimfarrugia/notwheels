#!/usr/bin/env python3
"""Real GPU load of the running game, from the driver's own busy-time counter (Linux, amdgpu). Adds no load.

Monitors such as btop take one snapshot at a time. The card is at 100% while drawing a frame and 0% while waiting
for the next, so their graphs show false waves of 0% and 100%.
"""
import glob, os, re, subprocess, sys, time

pids = [p for p in subprocess.run(["pgrep", "-f", "Godot_v4|NotWheels"], capture_output=True, text=True).stdout.split()
        if os.path.exists(f"/proc/{p}/exe") and re.search("Godot|NotWheels", os.readlink(f"/proc/{p}/exe"))]
if len(pids) != 1:
    sys.exit(f"Expected one running copy of the game, found {len(pids)}")


def busy_ns():
    clients = {}
    for path in glob.glob(f"/proc/{pids[0]}/fdinfo/*"):
        try:
            text = open(path).read()
        except OSError:
            continue
        client, gfx = re.search(r"drm-client-id:\s*(\d+)", text), re.search(r"drm-engine-gfx:\s*(\d+)", text)
        if client and gfx:
            clients[client[1]] = int(gfx[1])
    return sum(clients.values())


for _ in range(5):
    start, before = time.monotonic(), busy_ns()
    time.sleep(2)
    print(f"{100 * (busy_ns() - before) / 1e9 / (time.monotonic() - start):.0f}% busy")
