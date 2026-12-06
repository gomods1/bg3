"""Choose an entry of the open mod list by its text and press Enter, the way a player arrows to it
and presses Enter; then wait until the speech log says one of the given words (or a timeout) and
print the new spoken lines.

    python tools/pick.py "<text in the entry>" [wait-for-text] [timeout_s]

Run from the PowerShell tool (the key press needs the game window). Dev harness only.
"""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(__file__))
import game  # noqa: E402

SELECT = open(os.path.join(os.path.dirname(__file__), "console", "select.lua"), encoding="utf-8").read()


def speech_lines():
    try:
        with open(game.SPEECH_LOG, encoding="utf-8", errors="replace") as f:
            return f.read().splitlines()
    except OSError:
        return []


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    pattern = sys.argv[1]
    wait_for = sys.argv[2] if len(sys.argv) > 2 else None
    timeout = float(sys.argv[3]) if len(sys.argv) > 3 else 20
    escaped = pattern.replace("\\", "\\\\").replace("'", "\\'")
    chosen = str(game.lua_result("PATTERN='" + escaped + "'\n" + SELECT) or "").strip()
    if chosen.startswith("=>"):
        chosen = chosen[2:].strip()
    print("=>", chosen)
    if not chosen or chosen.startswith("not found") or chosen == "no screen":
        return 1
    before = len(speech_lines())
    game.press_keys(["enter"])
    end = time.time() + timeout
    while time.time() < end:
        time.sleep(0.5)
        new = speech_lines()[before:]
        if wait_for and any(wait_for in line for line in new):
            break
    for line in speech_lines()[before:]:
        print(line[:400])
    return 0


if __name__ == "__main__":
    sys.exit(main())
