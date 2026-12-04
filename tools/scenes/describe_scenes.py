"""Write audio descriptions of BG3's cinematic scenes with Claude, from the scene facts.

Input: extract/scenes_cache/scene_facts_all.json (tools/scenes/scene_facts.py all --json ...): per
dialog, per node, the line (en/es), the writers' notes and the timeline facts (shots, emotions,
animations, effects, visibility...).
Output: Mod/Mods/BG3Access/Descriptions/<es|en>/scenes/<dialog>.json
    { "_start": "what is seen when the scene opens", "<node uuid>": "what is seen on that node", ... }
(only nodes where something worth saying is seen; a value is a text spoken when the node starts,
 or [[seconds, text], ...] spoken along a long cinematic staging). The mod (Describe/Scenes.lua) speaks them as
the scene plays.

    python tools/scenes/describe_scenes.py condense NAME          # print what the model gets
    python tools/scenes/describe_scenes.py estimate [--all]        # input size and cost estimate
    python tools/scenes/describe_scenes.py run NAME [NAME ...]     # synchronous (pilot), writes files
    python tools/scenes/describe_scenes.py submit [--limit N] [--only-missing]   # Message Batches
    python tools/scenes/describe_scenes.py collect                 # fetch finished batches, write files
    python tools/scenes/describe_scenes.py status

Model: claude-opus-5-5 (Message Batches: half price). Results and batch ids are kept under
extract/scenes_cache/describe/ so a run can be resumed; raw answers are kept for review.
"""
import argparse
import json
import os
import re
import sys
import time

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FACTS = os.path.join(REPO, "extract", "scenes_cache", "scene_facts_all.json")
WORK = os.path.join(REPO, "extract", "scenes_cache", "describe")
OUT = os.path.join(REPO, "Mod", "Mods", "BG3Access", "Descriptions")
MODEL = "claude-opus-5-5"
EFFORT = "medium"
# Dialogs whose condensed text is longer than this are sent in parts (same header, node ranges).
CHUNK_CHARS = 60000
LANGS = ("es", "en")

# Price per million tokens (Opus 5.5, cached 2026-11-03) and the batch discount.
PRICE_IN, PRICE_OUT, BATCH = 4.0, 20.0, 0.5

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

SYSTEM = """You write audio description for blind players of Baldur's Gate 3, the way a professional audio describer writes for film. The player hears every voiced line, and a screen reader also reads each line's text. Your words fill in only what a sighted player SEES and a blind one would miss.

You get one dialogue scene: its nodes in graph order, each with the line (English and the game's Spanish), the writers' staging notes when there are any, and facts taken from the scene's timeline: camera shots, faces (emotion keys), animations, effects, sounds, who appears or vanishes, armour or clothing hidden, injuries (splatter), shape changes, movement.

Decide, node by node, whether something visible is worth saying. Most ordinary conversation nodes need nothing: say nothing for them. Describe:
- every node without a line (a pure cinematic moment): these are silent pictures, always describe them;
- actions and gestures (named animations), physical contact, someone arriving, leaving, falling, dying, kneeling, drawing a weapon, casting, transforming;
- magic and other effects, blood and wounds, things breaking, fire;
- clothing or armour coming off (intimate scenes: say plainly and tastefully what happens, as an audio describer of a film for adults would, without graphic detail);
- a face that changes the meaning of the words (a smile with a threat, tears, a glare) or a clear change of mood; emotion keys move every second or two with the speech, so read them as a mood curve and mention only what dominates or turns;
- what the staging notes say is shown (an object, a view, a reveal).
Also write "start": what is seen as the scene opens (who is there, where, doing what), only if the facts or notes give it; else leave it empty.

Rules:
- Be brief: one short sentence for most nodes, up to three for silent cinematic moments. Present tense. Most important first. No camera jargon ("close-up", "the camera pans") unless the framing itself shows something (then say what is shown).
- Never repeat or paraphrase the dialogue; never explain the story or guess intentions.
- Use only what the facts, notes and lines support. You may use what you know for certain about Baldur's Gate 3 (a character's well-known look), sparingly; never invent details.
- "Player" is the player's own character: address them as "you" in English and "tú" in Spanish ("Shadowheart te mira"). Party members shown as numbered slots are "one of your companions". Generic labels ("Goblin Brawler #2") become "un goblin" / "a goblin".
- Names of people, places and things: write them as the game's Spanish lines write them when writing Spanish.
- Spanish (Spain) is the main language: write it naturally, not as a translation. Then the English version with the same content.
- Each node is identified by its number "i". Several numbers can share one staging (marked "same staging as [n]"): their timeline facts are listed once, on the first. "at" is the time in seconds from the start of that staging when your words should be spoken (times in the facts use the same clock). A long silent cinematic needs several entries along its time (say every 5 to 15 s, at the moments things happen), all with the first node's number; an ordinary node needs one entry at 0. Do not describe the same thing twice. Each entry is spoken at about 15 characters per second and must end before the next entry's "at" (and before the staging ends): when moments come close together, merge them or keep the words short. Entries are at least 3 s apart.
- Return JSON only, matching the schema: nodes you leave out mean "nothing to say"."""

SCHEMA = {
    "type": "object",
    "properties": {
        "start": {
            "type": "object",
            "properties": {"es": {"type": "string"}, "en": {"type": "string"}},
            "required": ["es", "en"],
            "additionalProperties": False,
        },
        "nodes": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "i": {"type": "integer"},
                    "at": {"type": "number"},
                    "es": {"type": "string"},
                    "en": {"type": "string"},
                },
                "required": ["i", "at", "es", "en"],
                "additionalProperties": False,
            },
        },
    },
    "required": ["start", "nodes"],
    "additionalProperties": False,
}


# ---------------------------------------------------------------- condensing

def shot_words(name):
    """cam_subject1_OTS_player -> 'over the shoulder'; keeps custom names readable."""
    n = name.lower()
    for key, words in (("_ecu", "extreme close-up"), ("_cu", "close-up"), ("_mcu", "medium close-up"),
                       ("wideots", "wide over the shoulder"), ("_ots", "over the shoulder"),
                       ("wide", "wide"), ("_ms", "medium shot"), ("_ls", "long shot"), ("pov", "point of view")):
        if key in n:
            base = words
            break
    else:
        base = None
    # Custom shot names often say what they show: keep the tail words.
    tail = re.sub(r"^(q_)?cam_?(cust(om)?_)?", "", name, flags=re.I)
    tail = re.sub(r"(subject\d|player|_+)", " ", tail, flags=re.I).strip()
    if base and tail.lower().replace(" ", "") in ("cu", "mcu", "ots", "wideots", "ecu", "wide", "ms", "ls"):
        return base
    return f"{base}: {tail}" if base and tail else (base or tail or name)


def faces(emo, dur):
    """Per actor: the emotions held at least 0.8 s, consecutive repeats and Neutral dropped."""
    by = {}
    for t, actor, e in emo:
        by.setdefault(actor, []).append((t, e))
    out = []
    for actor, keys in by.items():
        keys.sort()
        seq = []
        for k, (t, e) in enumerate(keys):
            end = keys[k + 1][0] if k + 1 < len(keys) else (dur or t + 2)
            if end - t < 0.8 or e == "Neutral":
                continue
            if not seq or seq[-1] != e:
                seq.append(e)
        if seq:
            out.append(f"{actor}: {' > '.join(seq[:6])}{' ...' if len(seq) > 6 else ''}")
    return out


def cap(items, n, dur=0):
    n = int(n * max(1, dur / 10))
    return items[:n] + ([f"... {len(items) - n} more"] if len(items) > n else [])


def node_text(n, by_i):
    head = f"[{n['i']}] {n['c']}"
    if n.get("s"):
        head += f" - {n['s']}"
    if n.get("dur"):
        head += f" ({n['dur']:.1f} s)"
    lines = [head]
    if n.get("en"):
        lines.append(f"  EN: {n['en']}")
    if n.get("es") and n.get("es") != n.get("en"):
        lines.append(f"  ES: {n['es']}")
    if n.get("note"):
        lines.append(f"  staging note: {n['note']}")
    if n.get("vo"):
        lines.append(f"  voice note: {n['vo']}")
    if n.get("roll"):
        lines.append(f"  roll: {n['roll']}")
    if "same_as" in n:
        lines.append(f"  same staging as [{n['same_as']}]")
    f = n.get("f") or {}
    dur = n.get("dur") or 0
    if f.get("shot"):
        shots, last = [], None
        for s in f["shot"]:
            w = shot_words(s[2])
            if len(s) > 3 and s[3]:
                w += f" on {s[3]}"
            if w != last:
                shots.append(w)
                last = w
        lines.append("  shots: " + "; ".join(cap(shots, 6, dur)))
    fc = faces(f.get("emo", []), dur)
    if fc:
        lines.append("  faces: " + "; ".join(fc))
    if f.get("anim"):
        lines.append("  animations: " + "; ".join(cap([f"{a[2]} {a[3]} at {a[0]:.1f}s" for a in f["anim"]], 12, dur)))
    if f.get("pose"):
        lines.append("  poses: " + "; ".join(cap(sorted({f"{p[1]} {p[2]}" for p in f["pose"]}), 5)))
    if f.get("look"):
        looks = sorted({f"{l[1]} -> {l[2]}" for l in f["look"]})
        lines.append("  looks at: " + "; ".join(cap(looks, 5)))
    if f.get("fx"):
        lines.append("  effects: " + "; ".join(cap([f"{x[1]} at {x[0]:.1f}s" for x in f["fx"] if x[2] != "off"], 6, dur)))
    if f.get("sfx"):
        lines.append("  sounds: " + "; ".join(cap([s[1] for s in f["sfx"]], 8, dur)))
    for key, label in (("vis", "visibility"), ("fade", "fades"), ("party", "party"), ("weapon", "weapons"),
                       ("armor", "hidden equipment"), ("shape", "shape"), ("move", "moves"),
                       ("splat", "splatter"), ("location", "location change")):
        if f.get(key):
            lines.append(f"  {label}: " + "; ".join(cap([json.dumps(x, ensure_ascii=False) for x in f[key]], 6)))
    if n.get("jump") is not None:
        lines.append(f"  -> jump to [{n['jump']}]")
    if n.get("alias") is not None:
        lines.append(f"  -> alias of [{n['alias']}]")
    if n.get("next"):
        lines.append(f"  next: {n['next']}")
    return "\n".join(lines)


def header(dl):
    spk = ", ".join(f"{k}={v}" for k, v in dl.get("spk", {}).items())
    actors = ", ".join(dl.get("actors", []) if isinstance(dl.get("actors"), list) else [])
    return (f"Scene: {dl['d']} (category: {dl.get('cat')}; about {dl.get('dur') or 0:.0f} s of timeline)\n"
            f"Speakers: {spk}\nActors: {actors}\n")


def condense(dl):
    """The scene as text parts (one per chunk), each with the header."""
    by_i = {n["i"]: n for n in dl["nodes"]}
    blocks = [node_text(n, by_i) for n in dl["nodes"] if n["c"] not in ("jump", "alias") or n.get("f")]
    parts, cur, size = [], [], 0
    for b in blocks:
        if cur and size + len(b) > CHUNK_CHARS:
            parts.append(cur)
            cur, size = [], 0
        cur.append(b)
        size += len(b) + 1
    if cur:
        parts.append(cur)
    h = header(dl)
    out = []
    for k, p in enumerate(parts):
        note = f"(part {k + 1} of {len(parts)}{'; write start only in part 1' if len(parts) > 1 else ''})\n" if len(parts) > 1 else ""
        out.append(h + note + "\n" + "\n\n".join(p))
    return out


# ---------------------------------------------------------------- data

def load_facts():
    with open(FACTS, encoding="utf-8") as f:
        return json.load(f)["dialogs"]


def worth_describing(dl):
    """Dialogs with anything to show: authored shots, animations, effects or silent nodes."""
    for n in dl["nodes"]:
        f = n.get("f") or {}
        if any(k in f for k in ("shot", "anim", "fx", "vis", "armor", "shape", "move", "splat", "fade")):
            return True
        if n["c"] == "cinematic":
            return True
    return False


def request_params(text):
    return {
        "model": MODEL,
        "max_tokens": 32000,
        "system": SYSTEM,
        "output_config": {"effort": EFFORT, "format": {"type": "json_schema", "schema": SCHEMA}},
        "messages": [{"role": "user", "content": text}],
    }


def write_outputs(name, dl, answers):
    """answers: parsed JSON per part. Writes Descriptions/<lang>/scenes/<name>.json."""
    by_i = {n["i"]: n for n in dl["nodes"]}
    per = {lang: {} for lang in LANGS}
    for k, a in enumerate(answers):
        if k == 0:
            for lang in LANGS:
                s = (a.get("start") or {}).get(lang, "").strip()
                if s:
                    per[lang]["_start"] = s
        for item in sorted(a.get("nodes", []), key=lambda x: (x.get("i", 0), x.get("at") or 0)):
            n = by_i.get(item.get("i"))
            if not n:
                continue
            at = round(float(item.get("at") or 0), 1)
            for lang in LANGS:
                s = (item.get(lang) or "").strip()
                if s:
                    per[lang].setdefault(n["id"], []).append([at, s])
    # Alias nodes play their target's line and staging; the game may report the alias's own id.
    for n in dl["nodes"]:
        if n.get("alias") is not None and n["alias"] in by_i:
            target = by_i[n["alias"]]["id"]
            for lang in LANGS:
                if target in per[lang] and n["id"] not in per[lang]:
                    per[lang][n["id"]] = per[lang][target]
    # One entry at 0 is stored as plain text; timed tracks as [[at, text], ...].
    for lang in LANGS:
        for k, v in list(per[lang].items()):
            if isinstance(v, list) and len(v) == 1 and v[0][0] == 0:
                per[lang][k] = v[0][1]
    for lang in LANGS:
        d = os.path.join(OUT, lang, "scenes")
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump(per[lang], f, ensure_ascii=False, separators=(",", ":"))
            f.write("\n")
    return len(per["es"])


def parse_answer(msg):
    if msg.stop_reason == "refusal":
        return None, "refusal"
    text = next((b.text for b in msg.content if b.type == "text"), "")
    try:
        return json.loads(text), None
    except ValueError as e:
        return None, f"bad json ({msg.stop_reason}): {e}"


# ---------------------------------------------------------------- commands

def cmd_condense(args):
    dl = load_facts()[args.name]
    for p in condense(dl):
        print(p)
        print("=" * 60)


def cmd_estimate(args):
    facts = load_facts()
    names = [n for n, dl in facts.items() if args.all or worth_describing(dl)]
    chars = parts = 0
    for n in names:
        for p in condense(facts[n]):
            chars += len(p) + len(SYSTEM)
            parts += 1
    tok_in = chars / 3.2
    described = sum(1 for n in names for x in facts[n]["nodes"] if x.get("f") or x["c"] == "cinematic")
    tok_out = described * 0.4 * 2 * 45 + parts * 1500  # ~40% described, 2 languages, + thinking
    cost = (tok_in * PRICE_IN + tok_out * PRICE_OUT) / 1e6
    print(f"dialogs {len(names)}, requests {parts}, input ~{tok_in / 1e6:.1f} M tokens, output ~{tok_out / 1e6:.1f} M tokens")
    print(f"cost ~${cost:.0f} standard, ~${cost * BATCH:.0f} with Message Batches (estimate)")


def client():
    import anthropic
    return anthropic.Anthropic()


def cmd_run(args):
    facts = load_facts()
    c = client()
    os.makedirs(os.path.join(WORK, "raw"), exist_ok=True)
    for name in args.names:
        dl = facts[name]
        answers, usage = [], [0, 0]
        for k, text in enumerate(condense(dl)):
            with c.messages.stream(**request_params(text)) as stream:
                msg = stream.get_final_message()
            usage[0] += msg.usage.input_tokens
            usage[1] += msg.usage.output_tokens
            a, err = parse_answer(msg)
            with open(os.path.join(WORK, "raw", f"{name}.{k}.txt"), "w", encoding="utf-8") as f:
                f.write("".join(b.text for b in msg.content if b.type == "text"))
            if err:
                print(f"{name} part {k}: {err}")
                continue
            answers.append(a)
        n = write_outputs(name, dl, answers) if answers else 0
        cost = (usage[0] * PRICE_IN + usage[1] * PRICE_OUT) / 1e6
        print(f"{name}: {n} entries, {usage[0]} in / {usage[1]} out tokens, ${cost:.3f}")


def state_path():
    return os.path.join(WORK, "batches.json")


def load_state():
    try:
        with open(state_path(), encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        return {"batches": [], "done": {}}


def save_state(s):
    os.makedirs(WORK, exist_ok=True)
    with open(state_path(), "w", encoding="utf-8") as f:
        json.dump(s, f, indent=1)


def custom_id(name, k):
    # custom_id: 1-64 chars of [a-zA-Z0-9_-]
    cid = re.sub(r"[^A-Za-z0-9_-]", "_", name)[:58]
    return f"{cid}--{k}"


def cmd_submit(args):
    from anthropic.types.message_create_params import MessageCreateParamsNonStreaming
    from anthropic.types.messages.batch_create_params import Request
    facts = load_facts()
    st = load_state()
    names = [n for n, dl in facts.items() if worth_describing(dl)]
    if args.only_missing:
        names = [n for n in names if n not in st["done"]]
    names.sort()
    if args.limit:
        names = names[:args.limit]
    reqs, ids = [], {}
    for name in names:
        for k, text in enumerate(condense(facts[name])):
            cid = custom_id(name, k)
            ids[cid] = [name, k]
            reqs.append(Request(custom_id=cid, params=MessageCreateParamsNonStreaming(**request_params(text))))
    c = client()
    # Batches take up to 100,000 requests / 256 MB: split by 2000 requests to stay well inside.
    for start in range(0, len(reqs), 2000):
        chunk = reqs[start:start + 2000]
        b = c.messages.batches.create(requests=chunk)
        st["batches"].append({"id": b.id, "ids": {r["custom_id"]: ids[r["custom_id"]] for r in chunk}, "collected": False})
        save_state(st)
        print(f"batch {b.id}: {len(chunk)} requests")


def cmd_status(args):
    st = load_state()
    c = client()
    for b in st["batches"]:
        r = c.messages.batches.retrieve(b["id"])
        print(b["id"], r.processing_status, r.request_counts, "collected" if b["collected"] else "")
    print(f"dialogs written: {len(st['done'])}")


def cmd_collect(args):
    facts = load_facts()
    st = load_state()
    c = client()
    os.makedirs(os.path.join(WORK, "raw"), exist_ok=True)
    for b in st["batches"]:
        if b["collected"]:
            continue
        r = c.messages.batches.retrieve(b["id"])
        if r.processing_status != "ended":
            print(b["id"], "still", r.processing_status)
            continue
        parts = {}
        problems = []
        for res in c.messages.batches.results(b["id"]):
            name, k = b["ids"][res.custom_id]
            if res.result.type != "succeeded":
                problems.append(f"{name} part {k}: {res.result.type}")
                continue
            msg = res.result.message
            with open(os.path.join(WORK, "raw", f"{name}.{k}.txt"), "w", encoding="utf-8") as f:
                f.write("".join(x.text for x in msg.content if x.type == "text"))
            a, err = parse_answer(msg)
            if err:
                problems.append(f"{name} part {k}: {err}")
                continue
            parts.setdefault(name, {})[k] = a
        for name, got in parts.items():
            answers = [got[k] for k in sorted(got)]
            st["done"][name] = write_outputs(name, facts[name], answers)
        b["collected"] = True
        b["problems"] = problems
        save_state(st)
        print(f"{b['id']}: {len(parts)} dialogs written, {len(problems)} problems")
        for p in problems[:20]:
            print("  ", p)


def cmd_rewrite(args):
    """Rebuild the description files from the raw answers kept in WORK/raw (no API calls)."""
    facts = load_facts()
    raw = os.path.join(WORK, "raw")
    names = args.names or sorted({f.rsplit(".", 2)[0] for f in os.listdir(raw)})
    for name in names:
        answers = []
        k = 0
        while os.path.exists(os.path.join(raw, f"{name}.{k}.txt")):
            with open(os.path.join(raw, f"{name}.{k}.txt"), encoding="utf-8") as f:
                try:
                    answers.append(json.loads(f.read()))
                except ValueError:
                    pass
            k += 1
        if answers and name in facts:
            print(name, write_outputs(name, facts[name], answers))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("condense"); p.add_argument("name"); p.set_defaults(fn=cmd_condense)
    p = sub.add_parser("estimate"); p.add_argument("--all", action="store_true"); p.set_defaults(fn=cmd_estimate)
    p = sub.add_parser("run"); p.add_argument("names", nargs="+"); p.set_defaults(fn=cmd_run)
    p = sub.add_parser("submit"); p.add_argument("--limit", type=int); p.add_argument("--only-missing", action="store_true"); p.set_defaults(fn=cmd_submit)
    p = sub.add_parser("rewrite"); p.add_argument("names", nargs="*"); p.set_defaults(fn=cmd_rewrite)
    p = sub.add_parser("status"); p.set_defaults(fn=cmd_status)
    p = sub.add_parser("collect"); p.set_defaults(fn=cmd_collect)
    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
