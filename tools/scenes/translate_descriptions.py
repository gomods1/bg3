"""Translate the visual descriptions (English source, Spanish as reference) into the game's other
languages with Claude (Message Batches).

    python tools/scenes/translate_descriptions.py estimate
    python tools/scenes/translate_descriptions.py run-one LANG GROUP_INDEX   # synchronous sample
    python tools/scenes/translate_descriptions.py submit [--langs fr,de]
    python tools/scenes/translate_descriptions.py status
    python tools/scenes/translate_descriptions.py collect

Character names: only English and Spanish game text is installed, so the official names in the
other languages are not known here. Translations write a known character's name as a token
{{n<k>}}; Descriptions/names.json maps n<k> to a loca handle and the mod replaces the token at
runtime with Ext.Loca.GetTranslatedString(handle),
the game's own name in the player's language (Describe/Data). Names are kept in their base form.

Output: Mod/Mods/BG3Access/Descriptions/<code>/{images,videos}.json and scenes/<dialog>.json,
same shapes as the English files. Strings a request did not return stay missing (the mod falls
back to English for them); `collect` reports them and `submit --only-missing` resends them.
"""
import argparse
import json
import os
import pickle
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DESC = os.path.join(REPO, "Mod", "Mods", "BG3Access", "Descriptions")
CACHE = os.path.join(REPO, "extract", "scenes_cache")
WORK = os.path.join(CACHE, "translate")
FACTS = os.path.join(CACHE, "scene_facts_all.json")
MODEL = "claude-opus-5-5"
GROUP_CHARS = 7000
PRICE_IN, PRICE_OUT, BATCH = 4.0, 20.0, 0.5

LANGS = {
    "es-419": "Latin American Spanish (as the game's 'Español (Latinoamérica)' localization writes it)",
    "fr": "French", "de": "German", "it": "Italian", "pl": "Polish", "ru": "Russian",
    "uk": "Ukrainian", "tr": "Turkish", "pt-BR": "Brazilian Portuguese",
    "zh-Hans": "Simplified Chinese", "zh-Hant": "Traditional Chinese", "ja": "Japanese", "ko": "Korean",
}

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

SYSTEM = """You translate audio description for blind players of Baldur's Gate 3 into {lang}. The lines describe what is seen in the game's scenes, films and pictures; a screen reader speaks them while the game's own voices play.

Rules:
- Translate the English source faithfully and naturally, as a professional audio describer writing in {lang} would; where a Spanish (Spain) line is given, it is a second reference for meaning. Keep them as short as the source: they must be spoken in the same time.
- Present tense. "You" is the player's own character: address them in the second person singular, informal where the language has that distinction, as the game addresses the player.
- Use the established {lang} terms of the Baldur's Gate 3 / Dungeons & Dragons localization for creatures, places, spells and items (mind flayer, githyanki, tadpole, nautiloid, tiefling, Absolute...) when you know them.
- Character names listed in the glossary: write the token exactly (e.g. {{{{n12}}}}) instead of the name, every time that character is named. Keep the token in the base (nominative) form of the sentence: rephrase so the name does not need a case ending or a particle attached to it. Never translate or transliterate those names yourself. Names not in the glossary: keep them as in the English line.
- Return every id you were given, once, in the same order. JSON only."""

SCHEMA = {
    "type": "object",
    "properties": {
        "items": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {"id": {"type": "string"}, "t": {"type": "string"}},
                "required": ["id", "t"],
                "additionalProperties": False,
            },
        }
    },
    "required": ["items"],
    "additionalProperties": False,
}

GENERIC = re.compile(r"(^Player|^Narrator|^Party member|^\?|Generic|Behavior|^ORI |/|\d|^VFX|^Items$|^Civilian$|^Human$|^Dagger$)")


def load(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def write(p, data):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))
        f.write("\n")


# ------------------------------------------------------------------ source strings

def source_strings():
    """[(file_key, path_in_file, english, spanish)] for every description string.
    file_key: "images", "videos" or "scenes/<dialog>"; path: key or (key, index)."""
    out = []
    for set_name in ("images", "videos"):
        en, es = load(os.path.join(DESC, "en", set_name + ".json")), load(os.path.join(DESC, "es", set_name + ".json"))
        for k, v in en.items():
            if k.startswith("_"):
                continue
            if isinstance(v, str):
                if v:
                    out.append((set_name, (k,), v, es.get(k, "")))
            else:  # videos: list of {at, text}
                for i, e in enumerate(v):
                    sp = es.get(k, [])
                    out.append((set_name, (k, i), e["text"], sp[i]["text"] if i < len(sp) else ""))
    sdir = os.path.join(DESC, "en", "scenes")
    for f in sorted(os.listdir(sdir)):
        name = "scenes/" + f[:-5]
        en = load(os.path.join(sdir, f))
        es_path = os.path.join(DESC, "es", "scenes", f)
        es = load(es_path) if os.path.exists(es_path) else {}
        for k, v in en.items():
            if isinstance(v, str):
                out.append((name, (k,), v, es.get(k, "") if isinstance(es.get(k), str) else ""))
            else:
                sp = es.get(k) if isinstance(es.get(k), list) else []
                for i, beat in enumerate(v):
                    out.append((name, (k, i), beat[1], sp[i][1] if i < len(sp) else ""))
    return out


def name_table():
    """English character name -> loca handle (names used as speakers/actors in the scenes)."""
    en = pickle.load(open(os.path.join(CACHE, "loca_english.pkl"), "rb"))
    es = pickle.load(open(os.path.join(CACHE, "loca_spanish.pkl"), "rb"))
    by_text = {}
    for h, t in en.items():
        if t and len(t) < 40:
            by_text.setdefault(t, []).append(h)
    facts = load(FACTS)["dialogs"]
    wanted = {}
    for d in facts.values():
        for raw in list(d.get("spk", {}).values()) + list(d.get("actors", []) or []):
            m = re.match(r"^(.*?)(?: \((.*)\))?$", raw or "")
            name, es_name = m.group(1).strip(), m.group(2)
            if not name or GENERIC.search(name) or name not in by_text:
                continue
            handles = by_text[name]
            # Several strings can read the same in English ("Gale" is also the wind: Spanish
            # "Vendaval"; found in game 2026-11-30). Prefer the one whose Spanish is the scene's
            # Spanish name, else one whose Spanish is the English name itself (most character
            # names), else the first.
            pick = (next((h for h in handles if es_name and es.get(h) == es_name), None)
                    or next((h for h in handles if es.get(h) == name), None)
                    or handles[0])
            if name not in wanted or (es_name and es.get(pick) == es_name):
                wanted[name] = pick
    # The companions and well-known characters also appear in pictures and films.
    for name in ("Shadowheart", "Astarion", "Gale", "Lae'zel", "Karlach", "Wyll", "Minthara", "Halsin",
                 "Jaheira", "Minsc", "Gortash", "Orin", "Ketheric Thorm", "Raphael", "Withers", "Volo"):
        if name not in wanted and name in by_text:
            wanted[name] = next((h for h in by_text[name] if es.get(h) == name), by_text[name][0])
    return wanted


def cmd_names(a):
    """Rewrite Descriptions/names.json (the token ids do not change) and show how the main
    names read in Spanish."""
    names = name_table()
    name_ids(names)
    es = pickle.load(open(os.path.join(CACHE, "loca_spanish.pkl"), "rb"))
    for n in ("Gale", "Shadowheart", "Astarion", "Lae'zel", "Karlach", "Wyll", "Halsin", "Minsc", "Jaheira",
              "Minthara", "The Emperor", "Withers", "Raphael", "Gortash", "Orin", "Dammon", "Zevlor", "Volo"):
        if n in names:
            print(f"{n:12} -> {es.get(names[n])}")


def name_ids(names):
    """Stable short ids for the glossary: name -> "n<k>" (sorted by name), and the table
    Descriptions/names.json ("n<k>" -> loca handle) the mod resolves at runtime."""
    ids = {n: f"n{k + 1}" for k, n in enumerate(sorted(names))}
    write(os.path.join(DESC, "names.json"), {ids[n]: names[n] for n in sorted(names)})
    return ids


def groups(strings):
    """Lists of strings, a file never split, about GROUP_CHARS of English each."""
    out, cur, size, last = [], [], 0, None
    for s in strings:
        if cur and s[0] != last and size > GROUP_CHARS:
            out.append(cur)
            cur, size = [], 0
        cur.append(s)
        size += len(s[2])
        last = s[0]
    if cur:
        out.append(cur)
    return out


_name_re = {}


def name_regex(names):
    key = id(names)
    if key not in _name_re:
        alts = sorted(names, key=len, reverse=True)
        _name_re[key] = re.compile(r"(?<![\w'])(" + "|".join(re.escape(n) for n in alts) + r")(?![\w'])")
    return _name_re[key]


def prompt_for(group, names, ids, spanish=False):
    used = {}
    rx = name_regex(names)
    for _, _, en, _ in group:
        for m in rx.finditer(en):
            used[m.group(1)] = ids[m.group(1)]
    lines = []
    if used:
        lines.append("Glossary (write the token instead of the name):")
        for n, h in sorted(used.items()):
            lines.append(f"  {n} -> {{{{{h}}}}}")
        lines.append("")
    if spanish:
        lines.append("Lines (id | English | Spanish (Spain) reference):")
        for i, (_, _, en, es) in enumerate(group):
            lines.append(f"{i} | {en} | {es}")
    else:
        lines.append("Lines (id | English):")
        for i, (_, _, en, _) in enumerate(group):
            lines.append(f"{i} | {en}")
    return "\n".join(lines)


def params(lang, text):
    return {
        "model": MODEL,
        "max_tokens": 32000,
        "system": SYSTEM.format(lang=LANGS[lang]),
        "output_config": {"effort": "low", "format": {"type": "json_schema", "schema": SCHEMA}},
        "messages": [{"role": "user", "content": text}],
    }


# ------------------------------------------------------------------ writing

def apply(lang, group, answer, store):
    """store: file_key -> translated structure (built from the English file's shape)."""
    got = {}
    for it in answer.get("items", []):
        try:
            got[int(it["id"])] = it["t"].strip()
        except (KeyError, ValueError):
            pass
    missing = 0
    for i, (fk, path, _, _) in enumerate(group):
        t = got.get(i)
        if not t:
            missing += 1
            continue
        store.setdefault(fk, {})[path] = t
    return missing


def flush(lang, store):
    """Write every file of store for lang, shaped like the English file (missing strings left out)."""
    for fk, entries in store.items():
        en = load(os.path.join(DESC, "en", fk + ".json"))
        out = {}
        for k, v in en.items():
            if k.startswith("_"):
                continue
            if isinstance(v, str):
                if (k,) in entries:
                    out[k] = entries[(k,)]
            elif fk == "videos":
                track = [{"at": e["at"], "text": entries[(k, i)]} for i, e in enumerate(v) if (k, i) in entries]
                if track:
                    out[k] = track
            else:
                if all((k, i) in entries for i in range(len(v))):
                    out[k] = [[b[0], entries[(k, i)]] for i, b in enumerate(v)]
        write(os.path.join(DESC, lang, fk + ".json"), out)


# ------------------------------------------------------------------ commands

def client():
    import anthropic
    return anthropic.Anthropic()


def cmd_estimate(a):
    strings = source_strings()
    names = name_table()
    ids = name_ids(names)
    gs = groups(strings)
    chars_in = sum(len(prompt_for(g, names, ids)) + len(SYSTEM) for g in gs)
    chars_out = sum(len(s[2]) for s in strings) * 1.3 + 12 * len(strings)
    tin, tout = chars_in / 3.0 * len(LANGS), chars_out / 2.2 * len(LANGS)
    cost = (tin * PRICE_IN + tout * PRICE_OUT) / 1e6
    print(f"{len(strings)} strings, {len(gs)} groups x {len(LANGS)} languages = {len(gs) * len(LANGS)} requests; "
          f"{len(names)} names in the glossary")
    print(f"~{tin / 1e6:.1f} M input, ~{tout / 1e6:.1f} M output tokens: ~${cost:.0f} standard, ~${cost * BATCH:.0f} batch")


def cmd_run_one(a):
    strings, names = source_strings(), name_table()
    ids = name_ids(names)
    g = groups(strings)[a.index]
    with client().messages.stream(**params(a.lang, prompt_for(g, names, ids, a.lang == "es-419"))) as stream:
        msg = stream.get_final_message()
    text = next(b.text for b in msg.content if b.type == "text")
    ans = json.loads(text)
    for (fk, path, en, _), it in zip(g, ans["items"]):
        print(f"{en}\n  -> {it['t']}")
    print(msg.usage)


def state():
    p = os.path.join(WORK, "state.json")
    return load(p) if os.path.exists(p) else {"batches": []}


def save_state(s):
    write(os.path.join(WORK, "state.json"), s)


def cmd_submit(a):
    from anthropic.types.message_create_params import MessageCreateParamsNonStreaming
    from anthropic.types.messages.batch_create_params import Request
    langs = a.langs.split(",") if a.langs else list(LANGS)
    strings, names = source_strings(), name_table()
    ids = name_ids(names)
    gs = groups(strings)
    reqs = []
    for lang in langs:
        for gi, g in enumerate(gs):
            reqs.append(Request(custom_id=f"{lang}--{gi}", params=MessageCreateParamsNonStreaming(**params(lang, prompt_for(g, names, ids, lang == "es-419")))))
    c = client()
    st = state()
    for start in range(0, len(reqs), 2500):
        chunk = reqs[start:start + 2500]
        b = c.messages.batches.create(requests=chunk)
        st["batches"].append({"id": b.id, "n": len(chunk), "collected": False})
        save_state(st)
        print(f"batch {b.id}: {len(chunk)} requests")


def cmd_status(a):
    c = client()
    for b in state()["batches"]:
        r = c.messages.batches.retrieve(b["id"])
        print(b["id"], r.processing_status, r.request_counts, "collected" if b["collected"] else "")


def cmd_collect(a):
    strings, names = source_strings(), name_table()
    gs = groups(strings)
    c = client()
    st = state()
    raw = os.path.join(WORK, "raw")
    os.makedirs(raw, exist_ok=True)
    for b in st["batches"]:
        if b["collected"]:
            continue
        r = c.messages.batches.retrieve(b["id"])
        if r.processing_status != "ended":
            print(b["id"], "still", r.processing_status)
            continue
        for res in c.messages.batches.results(b["id"]):
            if res.result.type != "succeeded":
                print("  failed", res.custom_id, res.result.type)
                continue
            text = next((x.text for x in res.result.message.content if x.type == "text"), "")
            with open(os.path.join(raw, res.custom_id + ".json"), "w", encoding="utf-8") as f:
                f.write(text)
        b["collected"] = True
        save_state(st)
    # Rebuild every language from all raw answers (idempotent).
    for lang in LANGS:
        store, missing, answered = {}, 0, 0
        for gi, g in enumerate(gs):
            p = os.path.join(raw, f"{lang}--{gi}.json")
            if not os.path.exists(p):
                continue
            try:
                ans = json.loads(open(p, encoding="utf-8").read())
            except ValueError:
                missing += len(g)
                continue
            answered += 1
            missing += apply(lang, g, ans, store)
        if answered:
            flush(lang, store)
            print(f"{lang}: {answered}/{len(gs)} groups, {missing} strings missing")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("estimate").set_defaults(fn=cmd_estimate)
    sub.add_parser("names").set_defaults(fn=cmd_names)
    p = sub.add_parser("run-one"); p.add_argument("lang"); p.add_argument("index", type=int); p.set_defaults(fn=cmd_run_one)
    p = sub.add_parser("submit"); p.add_argument("--langs"); p.set_defaults(fn=cmd_submit)
    sub.add_parser("status").set_defaults(fn=cmd_status)
    sub.add_parser("collect").set_defaults(fn=cmd_collect)
    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
