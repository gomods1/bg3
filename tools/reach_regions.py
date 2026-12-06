"""Dev probe: which story sub-regions (DB_Subregion keys given) the host can reach by the engine's
routes (server, tools/console/reach_area.lua around each region's trigger). Slow: each region
can take seconds of server time.

    python tools/reach_regions.py KEY [KEY ...] [--radius 40] [--step 10]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import game  # noqa: E402

AREA = open(os.path.join(os.path.dirname(__file__), "console", "reach_area.lua"), encoding="utf-8").read()


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    args = sys.argv[1:]
    radius, step = 40, 10
    if "--radius" in args:
        i = args.index("--radius"); radius = int(args[i + 1]); del args[i:i + 2]
    if "--step" in args:
        i = args.index("--step"); step = int(args[i + 1]); del args[i:i + 2]
    for key in args:
        c = game.lua_result(
            "for _,row in ipairs(Osi.DB_Subregion:Get(nil,nil,nil,nil) or {}) do if tostring(row[2])=='%s' then "
            "local x,y,z=Osi.GetPosition(row[1]) return string.format('%%.1f,%%.1f,%%.1f',x,y,z) end end" % key,
            "server", timeout=20)
        c = str(c or "").replace("=>", "").strip()
        if not c:
            print(key, "no trigger")
            continue
        r = game.lua_result("CENTER={%s} RADIUS=%d STEP=%d\n%s" % (c, radius, step, AREA), "server", timeout=180)
        print(key, "(" + c + "):", str(r).replace("=>", "").strip())


if __name__ == "__main__":
    main()
