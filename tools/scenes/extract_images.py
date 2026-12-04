"""Extract the game's meaningful still images (loading screens, gazette illustrations, ...) as PNGs.

    python tools/scenes/extract_images.py [set ...]     # all sets by default

For each set: Divine pulls the files out of the pak into extract/images/_dds/<pak>/ (raw DDS/PNG,
kept so later runs skip the pak), then Pillow (12.x decodes BC1/BC3/BC7) writes
extract/images/<set>/<stem>.png, at most MAX_WIDTH pixels wide. No texconv needed.
The inventory (what each set is, how the mod can tell which image is up) is tools/scenes/IMAGES.md.
"""
import os
import re
import subprocess
import sys

from PIL import Image

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATA = r"S:\steam\steamapps\common\Baldurs Gate 3\Data"
DIVINE = os.path.join(REPO, "vendor", "lslib", "Packed", "Tools", "Divine.exe")
OUT = os.path.join(REPO, "extract", "images")
MAX_WIDTH = 1280
GUI = "Public/Game/GUI/Assets/"

# set name -> (pak, regex on the path inside the pak)
SETS = {
    "loading_screens": ("Game", GUI + r"LoadingScreen/.*\.DDS"),
    "gazette": ("Game", GUI + r"Book/(GazetteIllustrations/.*|gazette_bg1_v2|gazette_img_(top|bottom)_01)\.DDS"),
    "books": ("Game", GUI + r"Book/(Book_BG_B1|paper_Sheet|paper_Stack|scroll_[AB]_bg|tablet_[ABC]_bg|gith_disc_bg)\.DDS"),
    "tadpole_tree": ("Game", GUI + r"TadpoleTree/(Default_Brain|IllithidAbstract_BG|Infected_\d+)\.DDS"),
    "world_map": ("Game", GUI + r"Map/(BG3_Worldmap_A|worldMap_bg)\.DDS"),
    "first_run": ("Game", GUI + r"(Options/(gammaCalibration|sensitiveBG)|MainMenu/(menu_logo_2|splashMsg_d))\.DDS"),
    "options_previews": ("Game", GUI + r"Options/SettingsPreview/.*\.DDS"),
    "main_menu_scenes": ("Gustav", r"Mods/Gustav(Dev)?/Levels/SYS_Menuscreen_[A-Za-z0-9]+_[A-Z]/(thumbnail|banner)\.png"),
}


def extract(pak, pattern):
    dest = os.path.join(OUT, "_dds", pak)
    os.makedirs(dest, exist_ok=True)
    subprocess.run([DIVINE, "-g", "bg3", "-a", "extract-package", "-s", os.path.join(DATA, pak + ".pak"),
                    "-d", dest, "-x", pattern, "--use-regex"], check=True, stdout=subprocess.DEVNULL)
    rx = re.compile(pattern)
    for root, _, files in os.walk(dest):
        for f in files:
            path = os.path.join(root, f)
            rel = os.path.relpath(path, dest).replace(os.sep, "/")
            if rx.fullmatch(rel):
                yield rel, path


def png_name(rel):
    # level thumbnails share a file name: prefix the level
    m = re.search(r"Levels/(SYS_[^/]+)/(\w+)\.png$", rel)
    if m:
        return m.group(1) + "_" + m.group(2) + ".png"
    return os.path.splitext(os.path.basename(rel))[0] + ".png"


def convert(src, dst):
    im = Image.open(src)
    im.load()
    if im.width > MAX_WIDTH:
        im = im.resize((MAX_WIDTH, round(im.height * MAX_WIDTH / im.width)), Image.LANCZOS)
    im.save(dst, optimize=True)
    return im.size


def main(names):
    for name in names or SETS:
        pak, pattern = SETS[name]
        out = os.path.join(OUT, name)
        os.makedirs(out, exist_ok=True)
        n = 0
        for rel, path in sorted(extract(pak, pattern)):
            try:
                convert(path, os.path.join(out, png_name(rel)))
                n += 1
            except Exception as e:  # report and go on: one odd format must not stop the set
                print(f"  {rel}: {e}")
        print(f"{name}: {n} PNG in {out}")


if __name__ == "__main__":
    main(sys.argv[1:])
