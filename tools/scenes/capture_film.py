"""Capture frames of a film while the game plays it (Bink 2 cannot be decoded offline).

    python tools/scenes/capture_film.py OUT_DIR SECONDS [INTERVAL]

Grabs the game window's screen area every INTERVAL seconds (default 2) for SECONDS, as JPEG files
960 px wide named by the elapsed milliseconds (000000.jpg, 002000.jpg...), from the moment the
script starts. Start it the moment the film starts (the mod's speech log says "Vídeo"), and note
the offset. The frames are game material: they stay under extract/ (gitignored).
"""
import ctypes
import ctypes.wintypes as wt
import os
import sys
import time

import mss
from PIL import Image

user32 = ctypes.windll.user32


def game_rect():
    found = []

    @ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)
    def cb(h, _):
        t = ctypes.create_unicode_buffer(256)
        user32.GetWindowTextW(h, t, 256)
        if t.value.startswith("Baldur's Gate 3") and user32.IsWindowVisible(h):
            found.append(h)
        return True

    user32.EnumWindows(cb, 0)
    if not found:
        return None
    r = wt.RECT()
    user32.GetClientRect(found[0], ctypes.byref(r))
    pt = wt.POINT(0, 0)
    user32.ClientToScreen(found[0], ctypes.byref(pt))
    return {"left": pt.x, "top": pt.y, "width": r.right, "height": r.bottom}


def main():
    out, seconds = sys.argv[1], float(sys.argv[2])
    interval = float(sys.argv[3]) if len(sys.argv) > 3 else 2.0
    os.makedirs(out, exist_ok=True)
    rect = game_rect()
    if not rect:
        print("no game window")
        return 1
    t0 = time.monotonic()
    n = 0
    with mss.mss() as s:
        while True:
            el = time.monotonic() - t0
            if el > seconds:
                break
            img = s.grab(rect)
            im = Image.frombytes("RGB", img.size, img.rgb)
            im.thumbnail((960, 960))
            im.save(os.path.join(out, f"{int(el * 1000):06d}.jpg"), quality=80)
            n += 1
            nxt = t0 + n * interval
            time.sleep(max(0, nxt - time.monotonic()))
    print(f"{n} frames in {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
