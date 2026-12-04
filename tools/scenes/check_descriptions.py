"""Check that the scene descriptions attach to the right places.

    python tools/scenes/check_descriptions.py [--verbose]

For every Mod/Mods/BG3Access/Descriptions/<lang>/scenes/<dialog>.json:
  * the dialog exists in the scene facts (the name the server sends is the .lsj file name);
  * every key is "_start" or a node id of THAT dialog (the server sends CurrentNode.UUID);
  * Spanish and English describe the same nodes;
  * alias nodes carry their target's words (the game may report either id);
  * a node with words is a node that plays (not a jump), and timed tracks are sorted, start at
    or after 0, end inside the staging, and each beat fits before the next at ~15 characters/s;
  * no empty strings.
Also videos.json / images.json: same keys in both languages, tracks sorted.
Exit code 1 when an error (a description that cannot attach) is found; fit warnings are listed
but do not fail.
"""
import json
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FACTS = os.path.join(REPO, "extract", "scenes_cache", "scene_facts_all.json")
DESC = os.path.join(REPO, "Mod", "Mods", "BG3Access", "Descriptions")
LANGS = ("es", "en")
CPS = 15.0

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")


def load(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def main():
    verbose = "--verbose" in sys.argv
    facts = load(FACTS)["dialogs"]
    errors, warnings = [], []
    stats = {"dialogs": 0, "entries": 0, "timed": 0, "beats": 0, "start": 0}
    names = set()
    for lang in LANGS:
        d = os.path.join(DESC, lang, "scenes")
        if os.path.isdir(d):
            names |= {f[:-5] for f in os.listdir(d) if f.endswith(".json")}
    for name in sorted(names):
        dl = facts.get(name)
        if not dl:
            errors.append(f"{name}: no such dialog in the facts")
            continue
        by_id = {n["id"]: n for n in dl["nodes"]}
        by_i = {n["i"]: n for n in dl["nodes"]}
        per = {}
        for lang in LANGS:
            p = os.path.join(DESC, lang, "scenes", name + ".json")
            if not os.path.exists(p):
                errors.append(f"{name}: no {lang} file")
                continue
            try:
                per[lang] = load(p)
            except ValueError as e:
                errors.append(f"{name} [{lang}]: bad JSON: {e}")
        if len(per) < len(LANGS):
            continue
        stats["dialogs"] += 1
        keys = {lang: set(per[lang]) for lang in LANGS}
        if keys["es"] != keys["en"]:
            errors.append(f"{name}: es/en keys differ: {sorted(keys['es'] ^ keys['en'])[:4]}")
        for lang in LANGS:
            for k, v in per[lang].items():
                where = f"{name} [{lang}] {k[:8]}"
                if k == "_start":
                    if not isinstance(v, str) or not v.strip():
                        errors.append(f"{where}: empty opening")
                    if lang == "es":
                        stats["start"] += 1
                    continue
                n = by_id.get(k)
                if not n:
                    errors.append(f"{where}: not a node of this dialog")
                    continue
                if n["c"] == "jump":
                    errors.append(f"{where}: words on a jump node (never plays)")
                if lang == "es":
                    stats["entries"] += 1
                if isinstance(v, str):
                    if not v.strip():
                        errors.append(f"{where}: empty text")
                    continue
                if not isinstance(v, list) or not v:
                    errors.append(f"{where}: not text nor a track")
                    continue
                if lang == "es":
                    stats["timed"] += 1
                    stats["beats"] += len(v)
                dur = n.get("dur") or (by_i.get(n.get("alias"), {}) or {}).get("dur") or 0
                prev = None
                for j, beat in enumerate(v):
                    if not (isinstance(beat, list) and len(beat) == 2 and isinstance(beat[1], str) and beat[1].strip()):
                        errors.append(f"{where}: bad beat {beat!r}")
                        break
                    at = float(beat[0])
                    if at < 0 or (prev is not None and at < prev):
                        errors.append(f"{where}: beats out of order at {at}")
                    if dur and at > dur + 0.5:
                        warnings.append(f"{where}: beat at {at} s after the staging ends ({dur:.1f} s)")
                    nxt = float(v[j + 1][0]) if j + 1 < len(v) else (dur or None)
                    if nxt is not None and len(beat[1]) / CPS > (nxt - at) + 0.5:
                        warnings.append(f"{where}: beat at {at} s needs {len(beat[1]) / CPS:.1f} s, has {nxt - at:.1f} s")
                    prev = at
        # Alias nodes: the game may report the alias's own id.
        for n in dl["nodes"]:
            if n.get("alias") is None:
                continue
            target = by_i.get(n["alias"])
            if target and target["id"] in per["es"] and n["id"] not in per["es"]:
                errors.append(f"{name}: alias {n['id'][:8]} lacks its target's words")
    for set_name in ("images", "videos"):
        try:
            a, b = (load(os.path.join(DESC, lang, set_name + ".json")) for lang in LANGS)
        except (OSError, ValueError) as e:
            errors.append(f"{set_name}: {e}")
            continue
        if set(a) != set(b):
            errors.append(f"{set_name}: es/en keys differ: {sorted(set(a) ^ set(b))[:5]}")
        if set_name == "videos":
            for film, track in a.items():
                ats = [e["at"] for e in track]
                if ats != sorted(ats):
                    errors.append(f"videos {film}: not sorted")
                if len(track) != len(b.get(film, [])):
                    errors.append(f"videos {film}: es has {len(track)} entries, en {len(b.get(film, []))}")
    print(f"{stats['dialogs']} dialogs: {stats['entries']} described nodes ({stats['timed']} timed tracks, "
          f"{stats['beats']} beats), {stats['start']} openings")
    print(f"{len(errors)} errors, {len(warnings)} fit warnings")
    for e in errors[:40]:
        print("ERROR", e)
    for w in warnings[: (len(warnings) if verbose else 15)]:
        print("warn ", w)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
