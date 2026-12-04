#!/usr/bin/env python3
"""Scene facts per dialog node, from BG3's dialogs and their timelines (offline).

    python tools/scenes/scene_facts.py prepare            # extract + convert + index (idempotent)
    python tools/scenes/scene_facts.py show CRA_Crash      # print one dialog node by node
    python tools/scenes/scene_facts.py show CRA_Crash --raw-names   # keep internal names too
    python tools/scenes/scene_facts.py all --json out.json [--workers 8]
    python tools/scenes/scene_facts.py stats               # coverage counts (needs `all` once)

Standard library only; LSLib's Divine.exe (vendor/lslib) does the pak extraction and the
LSF -> LSJ conversion. Everything converted or cached lives under extract/ (gitignored).
Data model and caveats: tools/scenes/NOTES.md.
"""
import argparse
import collections
import glob
import json
import os
import pickle
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from multiprocessing import Pool

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
EXTRACT = os.path.join(REPO, 'extract')
CACHE = os.path.join(EXTRACT, 'scenes_cache')
TLCACHE = os.path.join(CACHE, 'tl')
GAME_DATA = os.environ.get('BG3_DATA', r'S:\steam\steamapps\common\Baldurs Gate 3\Data')
DIVINE = os.path.join(REPO, 'vendor', 'lslib', 'Packed', 'Tools', 'Divine.exe')
TL_VERSION = 6          # bump when the raw timeline fact format changes (invalidates tl cache)

# Emotion bit values -> names (Shared.pak Public/Shared/Animation/Emotions.lsf, EmotionToAnimSet).
# A key without "Emotion" is the default, Neutral (1 never appears explicitly in any timeline).
EMOTIONS = {1: 'Neutral', 2: 'Happy', 4: 'Thinking', 8: 'Angry', 16: 'Fear', 32: 'Sad', 64: 'Surprise',
            128: 'Disgust', 256: 'Sleeping', 512: 'Dead', 1024: 'Confusion', 2048: 'Pain'}
# TLSplatter channel SplatterType: order of esv::splatter::SplatterState (bg3se) - hypothesis.
SPLATTER = {0: 'Blood', 1: 'Bruises', 2: 'Dirt', 3: 'Sweat'}
# TLShowArmor channel index -> ItemSlot (bg3se Stats.inl) - hypothesis, not verified in game.
ITEM_SLOTS = ['Helmet', 'Breast', 'Cloak', 'MeleeMainHand', 'MeleeOffHand', 'RangedMainHand',
              'RangedOffHand', 'Ring', 'Underwear', 'Boots', 'Gloves', 'Amulet', 'Ring2', 'Wings',
              'Horns', 'Overhead', 'MusicalInstrument', 'VanityBody', 'VanityBoots']
CONSTRUCTOR_SHORT = {'TagAnswer': 'answer', 'TagQuestion': 'question', 'TagGreeting': 'greeting',
                     'TagCinematic': 'cinematic', 'Jump': 'jump', 'Alias': 'alias', 'RollResult': 'rollresult',
                     'ActiveRoll': 'activeroll', 'PassiveRoll': 'passiveroll', 'Visual State': 'visualstate',
                     'Trade': 'trade', 'Pop': 'pop', 'FallibleQuestionResult': 'fallible',
                     'Nested Dialog': 'nested'}
SKIP_ACTOR_TYPES = {'light', 'scenelight', 'pointTrigger', 'timeline', 'trigger'}


# --------------------------------------------------------------------------- Divine / prepare

def divine(*args):
    cmd = [DIVINE, '-g', 'bg3'] + list(args)
    r = subprocess.run(cmd, capture_output=True, text=True)
    out = (r.stdout or '') + (r.stderr or '')
    if r.returncode != 0 or '[FATAL]' in out:
        raise RuntimeError('Divine failed: ' + ' '.join(cmd) + '\n' + out[-2000:])
    return out


def winpath(p):
    return os.path.abspath(p).replace('\\', '/')


def pak(name):
    return winpath(os.path.join(GAME_DATA, name))


def extract_regex(pakname, dest, regex):
    divine('-a', 'extract-package', '-s', pak(pakname), '-d', winpath(dest), '--use-regex', '-x', regex)


def convert_dir(src, dst, out='lsj'):
    divine('-a', 'convert-resources', '-s', winpath(src), '-d', winpath(dst), '-i', 'lsf', '-o', out)


TL_REGEX = (r'^Public/[^/]+/Timeline/Generated/(?!.*_(Scene|Prefetch)\.lsf$).+\.lsf$'
            r'|^Public/[^/]+/Timeline/Generated/.+_Scene\.lsx$')
RES_REGEX = (r'^Public/[^/]+/Content/(?!Generated/HLOD|Assets/Tilesets).*_merged\.lsf$'
             r'|^Mods/[^/]+/(Levels|Globals)/[^/]+/(Characters|Items)/_merged\.lsf$'
             r'|^Public/[^/]+/RootTemplates/_merged\.lsf$')

STEPS = [
    # (marker path, description, function)
    ('Gustav_dialogs', 'dialogs (Gustav.pak)',
     lambda: extract_regex('Gustav.pak', os.path.join(EXTRACT, 'Gustav_dialogs'), r'^Mods/[^/]+/Story/Dialogs/.+\.lsj$')),
    ('Gustav_timelines', 'timelines (Gustav.pak)',
     lambda: extract_regex('Gustav.pak', os.path.join(EXTRACT, 'Gustav_timelines'), TL_REGEX)),
    ('Shared_timelines', 'timelines + dialogs (Shared.pak)',
     lambda: extract_regex('Shared.pak', os.path.join(EXTRACT, 'Shared_timelines'),
                           TL_REGEX + r'|^Mods/Shared[^/]*/Story/Dialogs/.+')),
    ('Gustav_timelines_lsj', 'timelines -> lsj',
     lambda: convert_dir(os.path.join(EXTRACT, 'Gustav_timelines'), os.path.join(EXTRACT, 'Gustav_timelines_lsj'))),
    ('Shared_timelines_lsj', 'shared timelines -> lsj',
     lambda: convert_dir(os.path.join(EXTRACT, 'Shared_timelines'), os.path.join(EXTRACT, 'Shared_timelines_lsj'))),
    ('scene_res', 'resource banks, characters, root templates',
     lambda: [extract_regex(p + '.pak', os.path.join(EXTRACT, 'scene_res', p), RES_REGEX)
              for p in ('Shared', 'Gustav', 'GustavX', 'Engine', 'Game')]),
    ('scene_res_lsj', 'resource banks -> lsj',
     lambda: convert_dir(os.path.join(EXTRACT, 'scene_res'), os.path.join(EXTRACT, 'scene_res_lsj'))),
    ('scene_tt', 'timeline templates (actor -> root template)',
     lambda: [extract_regex(p + '.pak', os.path.join(EXTRACT, 'scene_tt', p), r'^Public/[^/]+/TimelineTemplates/.*\.lsf$')
              for p in ('Gustav', 'Shared')]),
    ('scene_tt_lsj', 'timeline templates -> lsj',
     lambda: convert_dir(os.path.join(EXTRACT, 'scene_tt'), os.path.join(EXTRACT, 'scene_tt_lsj'))),
    ('scene_misc', 'speaker groups, animation short names, shared timeline scenes',
     lambda: [extract_regex(p + '.pak', os.path.join(EXTRACT, 'scene_misc', p),
                            r'^Public/[^/]+/Voice/SpeakerGroups\.lsf$|^Public/Shared/Animation/.*'
                            r'|^Public/[^/]+/Timeline/Scenes/.*\.lsx$')
              for p in ('Gustav', 'Shared')]),
    ('scene_misc_lsj', 'speaker groups -> lsj',
     lambda: convert_dir(os.path.join(EXTRACT, 'scene_misc'), os.path.join(EXTRACT, 'scene_misc_lsj'))),
    ('loca/english.xml', 'English strings', lambda: loca_step('English.pak', 'English', 'english')),
    ('loca/spanish.xml', 'Spanish strings', lambda: loca_step('Spanish/Spanish.pak', 'Spanish', 'spanish')),
]


def loca_step(pakname, folder, lang):
    os.makedirs(os.path.join(EXTRACT, 'loca'), exist_ok=True)
    loca = os.path.join(EXTRACT, 'loca', lang + '.loca')
    divine('-a', 'extract-single-file', '-s', winpath(os.path.join(GAME_DATA, 'Localization', pakname)),
           '-f', f'Localization/{folder}/{lang}.loca', '-d', winpath(loca))
    divine('-a', 'convert-loca', '-s', winpath(loca), '-d', winpath(loca[:-5] + '.xml'))


def prepare(force_index=False):
    for marker, desc, fn in STEPS:
        if os.path.exists(os.path.join(EXTRACT, marker)):
            continue
        print('prepare:', desc, flush=True)
        t = time.time()
        fn()
        print(f'  done in {time.time() - t:.0f} s', flush=True)
    os.makedirs(CACHE, exist_ok=True)
    if force_index or not os.path.exists(os.path.join(CACHE, 'index.pkl')):
        build_index()
    for lang in ('english', 'spanish'):
        if force_index or not os.path.exists(os.path.join(CACHE, f'loca_{lang}.pkl')):
            build_loca(lang)


# --------------------------------------------------------------------------- LSJ helpers

def val(o, default=None):
    """Value of an LSJ attribute ({'type','value'} or a TranslatedString {'handle'})."""
    if isinstance(o, dict):
        if 'handle' in o:
            return o['handle']
        return o.get('value', default)
    return default if o is None else o


def simp(o):
    if isinstance(o, dict):
        if 'type' in o and ('value' in o or 'handle' in o) and len(o) <= 4 and not any(isinstance(v, (list, dict)) for v in o.values()):
            return o.get('handle', o.get('value'))
        return {k: simp(v) for k, v in o.items()}
    if isinstance(o, list):
        return [simp(x) for x in o]
    return o


def load_json(path):
    with open(path, encoding='utf-8') as f:
        return json.load(f)


# --------------------------------------------------------------------------- index

def build_index():
    t0 = time.time()
    idx = {'anim': {}, 'effect': {}, 'sound': {}, 'timeline': {}, 'dialog': {}, 'shortname': {},
           'camera': {}, 'entity': {}, 'template': {}, 'group': {}, 'ttemplate': {}}
    for f in glob.glob(os.path.join(EXTRACT, 'scene_res_lsj', '*', 'Public', '**', 'Content', '**', '_merged.lsj'), recursive=True):
        d = load_json(f)
        for bank, v in d['save']['regions'].items():
            for lst in v.values():
                if not isinstance(lst, list):
                    continue
                for x in lst:
                    rid = val(x.get('ID'))
                    name = val(x.get('Name'))
                    if bank == 'AnimationBank':
                        idx['anim'][rid] = name
                    elif bank == 'EffectBank':
                        idx['effect'][rid] = name
                    elif bank == 'SoundBank':
                        idx['sound'][rid] = name
                    elif bank == 'TimelineBank':
                        idx['timeline'][rid] = (name, val(x.get('SourceFile'), ''), val(x.get('DialogResourceId')))
                    elif bank == 'DialogBank':
                        idx['dialog'][rid] = (name, val(x.get('SourceFile'), ''), val(x.get('automated')),
                                              val(x.get('EnableTimeline')))
    for f in glob.glob(os.path.join(EXTRACT, 'scene_res_lsj', '*', 'Mods', '*', '*', '*', '*', '_merged.lsj')):
        for x in load_json(f)['save']['regions'].get('Templates', {}).get('GameObjects', []):
            idx['entity'][val(x.get('MapKey'))] = (val(x.get('Name')), val(x.get('DisplayName')),
                                                   val(x.get('TemplateName')), val(x.get('Type')))
    for f in glob.glob(os.path.join(EXTRACT, 'scene_res_lsj', '*', 'Public', '*', 'RootTemplates', '_merged.lsj')):
        for x in load_json(f)['save']['regions'].get('Templates', {}).get('GameObjects', []):
            idx['template'][val(x.get('MapKey'))] = (val(x.get('Name')), val(x.get('DisplayName')),
                                                     val(x.get('ParentTemplateId')), val(x.get('Type')))
    for f in glob.glob(os.path.join(EXTRACT, 'scene_misc_lsj', '**', 'SpeakerGroups.lsj'), recursive=True):
        for x in load_json(f)['save']['regions']['SpeakerGroups'].get('SpeakerGroup', []):
            idx['group'][val(x.get('UUID'))] = (val(x.get('Name')), val(x.get('OverwriteSpeakerUuid')))
    for f in glob.glob(os.path.join(EXTRACT, 'scene_tt_lsj', '*', 'Public', '*', 'TimelineTemplates', '*', '*.lsj')):
        tl = os.path.basename(os.path.dirname(f))
        for x in load_json(f)['save']['regions'].get('Templates', {}).get('GameObjects', []):
            idx['ttemplate'][(tl, val(x.get('MapKey')))] = (val(x.get('ParentTemplateId')), val(x.get('Type')))
    for f in glob.glob(os.path.join(EXTRACT, 'scene_misc', '**', 'ShortNames.lsx'), recursive=True):
        s = open(f, encoding='utf-8-sig').read()
        for name, uid in re.findall(r'id="Name" type="FixedString" value="([^"]*)"/>\s*<attribute id="UUID" type="guid" value="([^"]*)"', s):
            idx['shortname'][uid] = name
    cam_re = re.compile(r'<node id="TLCameras">((?:\s*<attribute [^>]*/>)+)')
    attr_re = re.compile(r'id="(Identifier|Name)" type="[^"]*" value="([^"]*)"')
    scene_files = (glob.glob(os.path.join(EXTRACT, '*_timelines', 'Public', '*', 'Timeline', 'Generated', '*_Scene.lsx'))
                   + glob.glob(os.path.join(EXTRACT, 'scene_misc', '**', 'Timeline', 'Scenes', '**', '*.lsx'), recursive=True))
    for f in scene_files:
        s = open(f, encoding='utf-8-sig', errors='replace').read()
        for block in cam_re.findall(s):
            a = dict(attr_re.findall(block))
            if a.get('Identifier') and a.get('Name'):
                idx['camera'][a['Identifier']] = a['Name'].replace('&amp;', '&')
    with open(os.path.join(CACHE, 'index.pkl'), 'wb') as f:
        pickle.dump(idx, f, protocol=pickle.HIGHEST_PROTOCOL)
    print('index:', {k: len(v) for k, v in idx.items()}, f'{time.time() - t0:.0f} s', flush=True)


def build_loca(lang):
    d = {}
    for _, el in ET.iterparse(os.path.join(EXTRACT, 'loca', lang + '.xml')):
        if el.tag == 'content':
            d[el.get('contentuid')] = el.text or ''
            el.clear()
    with open(os.path.join(CACHE, f'loca_{lang}.pkl'), 'wb') as f:
        pickle.dump(d, f, protocol=pickle.HIGHEST_PROTOCOL)
    print(f'loca {lang}: {len(d)} strings', flush=True)


_IDX = None
_LOCA = {}


def index():
    global _IDX
    if _IDX is None:
        prepare()
        with open(os.path.join(CACHE, 'index.pkl'), 'rb') as f:
            _IDX = pickle.load(f)
    return _IDX


def loca(lang):
    if lang not in _LOCA:
        with open(os.path.join(CACHE, f'loca_{lang}.pkl'), 'rb') as f:
            _LOCA[lang] = pickle.load(f)
    return _LOCA[lang]


TAG_RE = re.compile(r'<[^>]+>')


def text(handle, lang):
    if not handle:
        return ''
    s = loca(lang).get(handle)
    if s is None:
        return ''
    return TAG_RE.sub('', s.replace('<br>', ' ')).strip()


# --------------------------------------------------------------------------- names

GUID_TAIL = re.compile(r'_?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$')


def pretty_internal(name):
    if not name:
        return ''
    n = GUID_TAIL.sub('', name)
    n = re.sub(r'^(S_|CINE_|TimelineTemplate_|GROUP_)', '', n)
    return n.replace('_', ' ').strip()


_USERS = None


def template_users():
    """root template -> display handle of the placed characters/items made from it (if unambiguous)."""
    global _USERS
    if _USERS is None:
        users = collections.defaultdict(set)
        for name, disp, tmpl, _ in index()['entity'].values():
            if tmpl and disp:
                users[tmpl].add(disp)
        _USERS = {k: next(iter(v)) for k, v in users.items()
                  if len({text(h, 'english') for h in v}) == 1}
    return _USERS


def template_chain_name(tid):
    """(display handle, internal name) for a root template: its own DisplayName, else the name of
    the placed character made from it (cinematic doubles: CINE_..._Minthara -> S_GOB_DrowCommander
    'Minthara'), else the nearest parent's DisplayName."""
    idx = index()
    users = template_users()
    first_internal = None
    seen = set()
    while tid and tid not in seen and len(seen) < 12:
        seen.add(tid)
        t = idx['template'].get(tid)
        if not t:
            break
        name, disp, parent, _ = t
        first_internal = first_internal or name
        if disp and text(disp, 'english'):
            return disp, first_internal
        if tid in users and text(users[tid], 'english'):
            return users[tid], first_internal
        tid = parent
    return None, first_internal


def name_of(uid):
    """{'en','es','internal'} for a character / item / template / speaker group uuid."""
    idx = index()
    disp = internal = None
    if uid in idx['group']:
        gname, over = idx['group'][uid]
        if over:
            r = name_of(over)
            if r['en']:
                return r
        if gname == 'GROUP_Players':
            return {'en': 'Player', 'es': 'Jugador', 'internal': gname}
        return {'en': pretty_internal(gname), 'es': '', 'internal': gname}
    if uid in idx['entity']:
        name, disp, tmpl, _ = idx['entity'][uid]
        internal = name
        if not (disp and text(disp, 'english')):
            disp, tname = template_chain_name(tmpl)
    elif uid in idx['template']:
        disp, internal = template_chain_name(uid)
    if disp and text(disp, 'english'):
        return {'en': text(disp, 'english'), 'es': text(disp, 'spanish'), 'internal': internal or ''}
    return {'en': pretty_internal(internal) if internal else '', 'es': '', 'internal': internal or ''}


ANIM_PREFIX = re.compile(r'^.*?_(?:Rig|RIG|rig)_(?:DFLT_)?')


def anim_name(aid, timeline_name=''):
    idx = index()
    n = idx['anim'].get(aid) or idx['shortname'].get(aid)
    if not n:
        return '?' + aid[:8]
    short = ANIM_PREFIX.sub('', n)
    short = re.sub(r'^(SCENE_|CINE_|DIAG_)', '', short)
    if timeline_name and short.startswith(timeline_name + '_'):
        short = short[len(timeline_name) + 1:]
    return short or n


# --------------------------------------------------------------------------- timeline -> raw facts

def tl_cache_path(lsj_path):
    rel = os.path.relpath(lsj_path, EXTRACT).replace('\\', '/').replace('/', '__')
    return os.path.join(TLCACHE, rel[:-4] + '.json')


def r2(x):
    return round(float(x or 0), 2)


def keys_of(c):
    k = c.get('Keys')
    if not k:
        return []
    return k[0].get('Key', []) if isinstance(k[0], dict) else []


def raw_timeline(lsj_path):
    """Compact raw facts of one timeline (actor uuids and resource ids unresolved). Cached."""
    cp = tl_cache_path(lsj_path)
    if os.path.exists(cp) and os.path.getmtime(cp) >= os.path.getmtime(lsj_path):
        r = load_json(cp)
        if r.get('v') == TL_VERSION:
            return r
    d = load_json(lsj_path)
    tc = simp(d['save']['regions'].get('TimelineContent') or {})
    eff = (tc.get('Effect') or [{}])[0]
    phases = []
    acc = 0.0
    for p in (eff.get('Phases') or [{}])[0].get('Phase', []):
        phases.append([p.get('DialogNodeId'), r2(acc), r2(p.get('Duration'))])
        acc += float(p.get('Duration') or 0)
    node_phase = {}
    for o in (tc.get('TimelinePhases') or [{}])[0].get('Object', []):
        for m in o.get('Object', []) if isinstance(o, dict) else []:
            node_phase[m.get('MapKey')] = m.get('MapValue')
    for i, p in enumerate(phases):
        if p[0]:
            node_phase.setdefault(p[0], i)
    actors = {}
    for o in (tc.get('TimelineActorData') or [{}])[0].get('TimelineActorData', [{}])[0].get('Object', []):
        v = o['Value'][0]
        a = {'t': v.get('ActorTypeId')}
        for k_src, k_dst in (('Speaker', 'spk'), ('Camera', 'cam'), ('AttachTo', 'at'), ('LookAt', 'la'),
                             ('ResourceId', 'res'), ('IsPlayer', 'pl'), ('ActorType', 'bind')):
            if k_src in v:
                a[k_dst] = v[k_src]
        actors[o['MapKey']] = a
    census = collections.Counter()
    ev = collections.defaultdict(list)    # phase -> [kind, t0, t1, actor, value]

    def add(c, kind, t0, t1, actor, value):
        ph = c.get('PhaseIndex', 0)
        ev[str(ph)].append([kind, r2(t0), None if t1 is None else r2(t1), actor, value])

    for c in (eff.get('EffectComponents') or [{}])[0].get('EffectComponent', []):
        typ = c.get('Type')
        census[typ] += 1
        act = (c.get('Actor') or [{}])[0]
        actor = act.get('UUID') if isinstance(act, dict) else None
        t0 = c.get('StartTime', 0.0)
        t1 = c.get('EndTime', t0)
        keys = keys_of(c)
        if c.get('IsMimicry') and typ in ('TLEmotionEvent', 'TLAttitudeEvent', 'TLLookAtEvent'):
            continue    # mimicry tracks copy another actor's performance onto the party (peanuts)
        if typ == 'TLVoice':
            add(c, 'say', t0, t1, actor, c.get('DialogNodeId'))
        elif typ in ('TLAnimation', 'TLLayeredAnimation', 'TLAdditiveAnimation'):
            add(c, 'anim', t0, t1, actor, c.get('AnimationSourceId'))
        elif typ == 'TLEmotionEvent':
            for k in keys:
                add(c, 'emo', k.get('Time', 0), None, actor, k.get('Emotion', 1))
        elif typ == 'TLAttitudeEvent':
            for k in keys:
                if k.get('Pose'):
                    add(c, 'pose', k.get('Time', 0), None, actor, k.get('Pose'))
        elif typ == 'TLLookAtEvent':
            if act.get('PeanutOverride'):
                continue
            for k in keys:
                add(c, 'look', k.get('Time', 0), None, actor, k.get('Target') or '')
        elif typ == 'TLShot':
            cams = [x.get('Object') for x in (c.get('CameraContainer') or []) if isinstance(x, dict) and x.get('Object')]
            add(c, 'shot', t0, t1, cams[0] if cams else None, 'auto' if c.get('AutomatedCamera') else None)
        elif typ in ('TLShowVisual', 'TLShowWeapon', 'TLShowPeanuts', 'TLPlayEffectEvent'):
            field = {'TLShowVisual': 'ShowVisual', 'TLShowWeapon': 'ShowWeapon', 'TLShowPeanuts': 'ShowPeanuts',
                     'TLPlayEffectEvent': 'PlayEffect'}[typ]
            kind = {'TLShowVisual': 'vis', 'TLShowWeapon': 'weapon', 'TLShowPeanuts': 'party',
                    'TLPlayEffectEvent': 'fx'}[typ]
            if keys:
                for k in keys:
                    add(c, kind, k.get('Time', 0), None, actor, bool(k.get(field, True)))
            # an effect track without keys triggers nothing (such tracks sit in thousands of
            # phases where the effect plainly does not play, e.g. MindMeld in 16k phases)
        elif typ == 'TLShowArmor':
            chans = (c.get('Channels') or [{}])[0].get('', []) if c.get('Channels') else []
            per_t = collections.defaultdict(list)
            for i, ch in enumerate(chans):
                for k in keys_of(ch) if isinstance(ch, dict) else []:
                    per_t[r2(k.get('Time', 0))].append((i, bool(k.get('Value', True))))
            for tk, lst in sorted(per_t.items()):
                hidden = [i for i, v in lst if not v]
                add(c, 'armor', tk, None, actor, hidden)
        elif typ == 'TLSplatter':
            for ch in (c.get('Channels') or [{}])[0].get('Channel', []):
                for k in keys_of(ch):
                    add(c, 'splat', k.get('Time', 0), None, actor, [ch.get('SplatterType', 0), r2(k.get('Value', 0))])
        elif typ == 'TLShapeShift':
            for k in keys:
                add(c, 'shape', k.get('Time', 0), None, actor, k.get('TemplateId') or '')
        elif typ == 'TLSoundEvent':
            for k in keys:
                if k.get('SoundEventID'):
                    add(c, 'sfx', k.get('Time', 0), None, actor, k.get('SoundEventID'))
        elif typ in ('TLSwitchStageEvent', 'TLSwitchLocationEvent'):
            for k in keys:
                sid = k.get('SwitchStageEventID') or k.get('SwitchLocationEventID')
                if sid:
                    add(c, 'stage' if typ == 'TLSwitchStageEvent' else 'location', k.get('Time', 0), None, None, sid)
        elif typ == 'TLTransform':
            chans = (c.get('TransformChannels') or [{}])[0].get('TransformChannel', [])
            pos = []
            for ch in chans[:3]:
                ks = keys_of(ch)
                vals = [k.get('Value', 0.0) for k in ks if isinstance(k.get('Value', 0.0), (int, float))]
                pos.append((vals[0], vals[-1]) if vals else (0.0, 0.0))
            if len(pos) == 3:
                dist = sum((b - a) ** 2 for a, b in pos) ** 0.5
                if dist >= 1.0:
                    add(c, 'move', t0, t1, actor, r2(dist))
        elif typ == 'TLMaterial':
            for node in (c.get('MaterialParameter') or [{}])[0].get('Node', []):
                pname = node.get('MaterialParameterName') or ''
                if 'pacity' not in pname:
                    continue
                ks = keys_of((node.get('MaterialParameter') or [{}])[0])
                vals = [k.get('Value', 0.0) for k in ks if isinstance(k.get('Value', 0.0), (int, float))]
                if vals and abs(vals[-1] - vals[0]) >= 0.5:
                    add(c, 'fade', ks[0].get('Time', 0), ks[-1].get('Time', 0), actor, [r2(vals[0]), r2(vals[-1])])
        elif typ == 'TLPlayRate':
            for k in keys:
                if 'Speed' in k:
                    add(c, 'speed', k.get('Time', 0), None, None, r2(k['Speed']))
    r = {'v': TL_VERSION, 'name': os.path.basename(lsj_path)[:-4], 'dur': r2(eff.get('Duration')),
         'phases': phases, 'node_phase': node_phase, 'actors': actors, 'ev': ev, 'census': census}
    os.makedirs(TLCACHE, exist_ok=True)
    with open(cp, 'w', encoding='utf-8') as f:
        json.dump(r, f, separators=(',', ':'))
    return r


def timeline_lsj_for(source_file):
    """Converted .lsj path of a timeline SourceFile (Public/.../X.lsf); converts on demand."""
    rel = source_file.rsplit('.', 1)[0] + '.lsj'
    for root in ('Gustav_timelines_lsj', 'Shared_timelines_lsj'):
        p = os.path.join(EXTRACT, root, rel)
        if os.path.exists(p):
            return p
    # not converted yet: pull it out of the pak and convert it
    for pakname, root in (('Gustav.pak', 'Gustav_timelines'), ('Shared.pak', 'Shared_timelines')):
        lsf = os.path.join(EXTRACT, root, source_file)
        try:
            if not os.path.exists(lsf):
                os.makedirs(os.path.dirname(lsf), exist_ok=True)
                divine('-a', 'extract-single-file', '-s', pak(pakname), '-f', source_file, '-d', winpath(lsf))
            out = os.path.join(EXTRACT, root + '_lsj', rel)
            os.makedirs(os.path.dirname(out), exist_ok=True)
            divine('-a', 'convert-resource', '-s', winpath(lsf), '-d', winpath(out))
            return out
        except RuntimeError:
            continue
    return None


# --------------------------------------------------------------------------- dialogs

def dialog_files():
    out = {}
    for root in ('Gustav_dialogs', 'Shared_timelines'):
        for f in glob.glob(os.path.join(EXTRACT, root, 'Mods', '*', 'Story', 'Dialogs', '**', '*.lsj'), recursive=True):
            out.setdefault(os.path.basename(f)[:-4], f)
    return out


def read_dialog(path):
    d = load_json(path)['save']['regions']['dialog']
    speakers = {}
    for sl in d.get('speakerlist', []):
        for s in sl.get('speaker', []):
            speakers[int(val(s.get('index')))] = {'list': [u for u in (val(s.get('list')) or '').split(';') if u],
                                                  'map': val(s.get('SpeakerMappingId'))}
    nodes = {}
    order_in_file = []
    for n in (d.get('nodes') or [{}])[0].get('node', []):
        uid = val(n.get('UUID'))
        ed = {}
        for e in (n.get('editorData') or [{}])[0].get('data', []):
            ed[val(e.get('key'))] = val(e.get('val')) or ''
        handles = []
        for tt in n.get('TaggedTexts', []):
            for t in tt.get('TaggedText', []):
                for tts in t.get('TagTexts', []):
                    for x in tts.get('TagText', []):
                        h = val(x.get('TagText'))
                        if h and h not in handles:
                            handles.append(h)
        children = [val(c.get('UUID')) for ch in n.get('children', []) for c in ch.get('child', [])]
        node = {'id': uid, 'c': val(n.get('constructor')), 'spk': val(n.get('speaker'), None), 'texts': handles,
                'children': children, 'ed': ed, 'end': bool(val(n.get('endnode'))),
                'jump': val(n.get('jumptarget')), 'alias': val(n.get('SourceNode')),
                'group': val(n.get('GroupID')), 'gi': val(n.get('GroupIndex')),
                'success': val(n.get('Success')), 'skill': val(n.get('Skill')), 'ability': val(n.get('Ability')),
                'nested': val(n.get('NestedDialogNodeUUID'))}
        nodes[uid] = node
        order_in_file.append(uid)
    roots = [val(r.get('RootNodes')) for r in (d.get('nodes') or [{}])[0].get('RootNodes', [])]
    return {'uuid': val(d.get('UUID')), 'timeline': val(d.get('TimelineId')), 'category': val(d.get('category')),
            'speakers': speakers, 'nodes': nodes, 'roots': roots, 'file_order': order_in_file}


def play_order(dlg):
    """Depth-first from the roots in child order; each node once; unreachable nodes last."""
    seen, out = set(), []
    stack = list(reversed(dlg['roots']))
    while stack:
        uid = stack.pop()
        if uid in seen or uid not in dlg['nodes']:
            continue
        seen.add(uid)
        out.append(uid)
        n = dlg['nodes'][uid]
        nxt = list(n['children'])
        if n['jump']:
            nxt.append(n['jump'])
        for c in reversed(nxt):
            if c not in seen:
                stack.append(c)
    out += [u for u in dlg['file_order'] if u not in seen]
    return out


# --------------------------------------------------------------------------- assemble

def clean_note(s):
    s = (s or '').strip()
    if not s or s.lower() in ('<placeholder>', 'placeholder'):
        return ''
    return re.sub(r'\s*\r?\n\s*', ' / ', s)


def speaker_names(dlg):
    out = {}
    for i, s in dlg['speakers'].items():
        names = [name_of(u) for u in s['list']]
        en = ' / '.join(dict.fromkeys(n['en'] or n['internal'] or '?' for n in names)) or f'speaker {i}'
        es = ' / '.join(dict.fromkeys(n['es'] or n['en'] or n['internal'] or '?' for n in names)) or en
        out[i] = {'en': en, 'es': es}
    out[-666] = {'en': 'Narrator', 'es': 'Narrador'}
    return out


def actor_labels(raw, dlg, spk, tl_id):
    """uuid -> label (English display name); also label -> Spanish name."""
    idx = index()
    labels, es, used = {}, {}, collections.Counter()
    peanut = 0

    def uniq(base):
        used[base] += 1
        return base if used[base] == 1 else f'{base} #{used[base]}'

    for uid, a in raw['actors'].items():
        t = a.get('t')
        if t in SKIP_ACTOR_TYPES or t in ('scenecam', 'vcam'):
            continue
        if 'spk' in a and a['spk'] in spk:
            lab = spk[a['spk']]['en']
            labels[uid] = lab
            es[lab] = spk[a['spk']]['es']
            continue
        if t == 'narrator':
            labels[uid] = 'Narrator'
            continue
        if t == 'peanut':
            peanut += 1
            lab = f'Party member {peanut}'
            labels[uid] = lab
            es[lab] = f'Miembro del grupo {peanut}'
            continue
        if t == 'effect':
            labels[uid] = 'fx:' + (idx['effect'].get(a.get('res')) or '?')
            continue
        tt = idx['ttemplate'].get((tl_id, uid))
        if tt:
            disp, internal = template_chain_name(tt[0])
            if disp and text(disp, 'english'):
                lab = uniq(text(disp, 'english'))
                es[lab] = text(disp, 'spanish')
            else:
                lab = uniq(pretty_internal(internal) or t)
        else:
            n = name_of(uid)
            lab = uniq(n['en'] or f'{t} {uid[:8]}')
            if n['es']:
                es[lab] = n['es']
        labels[uid] = lab
    return labels, es


def camera_label(raw, cam_uid, labels):
    a = raw['actors'].get(cam_uid or '', {})
    name = index()['camera'].get(a.get('cam'), '') if a else ''
    return name or ('camera' if cam_uid else 'auto'), labels.get(a.get('la'), ''), labels.get(a.get('at'), '')


def phase_facts(raw, ph, labels, tl_name, keep_sfx=True, node_num=None, locs=None):
    """Facts of one phase, times relative to its start, dropping unlabeled actors and repeats."""
    idx = index()
    start = raw['phases'][ph][1] if ph < len(raw['phases']) else 0.0
    f = collections.defaultdict(list)
    last = {}
    evs = sorted(raw['ev'].get(str(ph), []), key=lambda e: (e[1], e[0]))
    for kind, t0, t1, actor, value in evs:
        rt0 = round(t0 - start, 1)
        rt1 = None if t1 is None else round(t1 - start, 1)
        who = labels.get(actor) if actor else None
        if kind == 'shot':
            cam, on, frm = camera_label(raw, actor, labels)
            item = [rt0, rt1, cam] + ([on] if on else []) + ([frm] if frm and frm != on else [])
            if f['shot'] and f['shot'][-1][2:] == item[2:] and abs(f['shot'][-1][1] - rt0) < 0.05:
                f['shot'][-1][1] = rt1      # same camera continued
            else:
                f['shot'].append(item)
            continue
        if kind == 'stage':
            if rt0 > 0.05:
                f['stage'].append(rt0)
            continue
        if kind == 'location':
            if locs is not None:
                locs.setdefault(value, len(locs) + 1)
                f['location'].append([rt0, locs[value]])
            continue
        if kind == 'speed':
            f['speed'].append([rt0, value])
            continue
        if kind == 'party':
            f['party'].append([rt0, 'show' if value else 'hide'])
            continue
        if kind in ('fx', 'fxspan'):
            name = labels.get(actor) or ('fx:' + (idx['effect'].get(raw['actors'].get(actor, {}).get('res')) or '?'))
            name = name[3:] if name.startswith('fx:') else name
            f['fx'].append([rt0, name, 'on' if value else 'off'])
            continue
        if kind == 'sfx':
            sname = idx['sound'].get(value, '?')
            if keep_sfx and not sname.startswith('Cinematic_Systemic'):
                f['sfx'].append([rt0, sname])
            continue
        if not who or who.startswith('fx:'):
            continue
        if kind == 'say':
            f['say'].append([rt0, rt1, who] + ([node_num[value]] if node_num and value in node_num else []))
        elif kind == 'anim':
            name = anim_name(value, tl_name)
            if f['anim'] and f['anim'][-1][2] == who and f['anim'][-1][3] == name and abs(f['anim'][-1][0] - rt0) < 0.05:
                continue
            f['anim'].append([rt0, rt1, who, name])
        elif kind == 'emo':
            e = EMOTIONS.get(value, str(value))
            if last.get(('emo', who)) == e or (e == 'Neutral' and rt0 <= 0.05):
                continue
            last[('emo', who)] = e
            f['emo'].append([rt0, who, e])
        elif kind == 'pose':
            if who.startswith('Party member'):
                continue
            p = idx['shortname'].get(value, value[:8])
            p = re.sub(r'^DIAG_(Pose_)?', '', p)
            if last.get(('pose', who)) == p or re.match(r'^Stand_[LR]_Forward_\d+$', p):
                continue
            last[('pose', who)] = p
            f['pose'].append([rt0, who, p])
        elif kind == 'look':
            tgt = labels.get(value, '') if value else ''
            if not tgt and value:
                tgt = 'camera' if raw['actors'].get(value, {}).get('t') in ('scenecam', 'vcam') else 'something'
            if last.get(('look', who)) == tgt or tgt == who:
                continue
            last[('look', who)] = tgt
            if tgt:
                f['look'].append([rt0, who, tgt])
        elif kind in ('vis', 'weapon'):
            v = 'show' if value else 'hide'
            if last.get((kind, who)) == v or (v == 'show' and rt0 <= 0.05 and (kind, who) not in last):
                continue
            last[(kind, who)] = v
            f[kind].append([rt0, who, v])
        elif kind == 'armor':
            f['armor'].append([rt0, who, [ITEM_SLOTS[i] if i < len(ITEM_SLOTS) else str(i) for i in value]])
        elif kind == 'splat':
            f['splat'].append([rt0, who, SPLATTER.get(value[0], str(value[0])), value[1]])
        elif kind == 'shape':
            disp, internal = template_chain_name(value)
            f['shape'].append([rt0, who, text(disp, 'english') if disp else pretty_internal(internal) or value[:8]])
        elif kind == 'move':
            f['move'].append([rt0, rt1, who, value])
        elif kind == 'fade':
            f['fade'].append([rt0, rt1, who, value[0], value[1]])
    # drop effect toggles that only switch things off at the phase start (setup noise), and fold
    # identical entries (twenty torches lit at once) into one with a count
    if f.get('fx'):
        f['fx'] = [x for x in f['fx'] if not (x[2] == 'off' and x[0] <= 0.05)]
    for k in ('fx', 'sfx'):
        if f.get(k):
            cnt = collections.Counter(tuple(x) for x in f[k])
            f[k] = [list(x) + ([n] if n > 1 else []) for x, n in cnt.items()]
    return {k: v for k, v in f.items() if v}


def is_automated(name, dlg):
    """DialogBank 'automated' flag (ambient lines played in the world, no cinematic camera)."""
    idx = index()
    tl = idx['timeline'].get(dlg['timeline']) if dlg['timeline'] else None
    if tl and tl[2] in idx['dialog']:
        return bool(idx['dialog'][tl[2]][2])
    for n, _, auto, _ in idx['dialog'].values():
        if n == name:
            return bool(auto)
    return None


def build_dialog(name, path, raw_names=False, keep_sfx=True):
    idx = index()
    dlg = read_dialog(path)
    spk = speaker_names(dlg)
    tl = idx['timeline'].get(dlg['timeline']) if dlg['timeline'] else None
    raw = None
    if tl:
        lsj = timeline_lsj_for(tl[1])
        if lsj:
            raw = raw_timeline(lsj)
    labels, es_names = (actor_labels(raw, dlg, spk, dlg['timeline']) if raw else ({}, {}))
    order = play_order(dlg)
    num = {u: i for i, u in enumerate(order)}
    done_phases = {}
    locs = {}
    out_nodes = []
    for uid in order:
        n = dlg['nodes'][uid]
        e = {'i': num[uid], 'id': uid, 'c': CONSTRUCTOR_SHORT.get(n['c'], n['c'])}
        if n['spk'] is not None and n['spk'] != -1:
            e['s'] = spk.get(n['spk'], {'en': f"speaker {n['spk']}"})['en']
        src = n
        if n['c'] == 'Alias' and n['alias'] in dlg['nodes']:
            src = dlg['nodes'][n['alias']]
            e['alias'] = num.get(n['alias'])
        en = ' | '.join(t for t in (text(h, 'english') for h in src['texts']) if t)
        es = ' | '.join(t for t in (text(h, 'spanish') for h in src['texts']) if t)
        if en:
            e['en'] = en
        if es:
            e['es'] = es
        note = clean_note(n['ed'].get('CinematicNodeContext'))
        if note:
            e['note'] = note
        vo = clean_note(n['ed'].get('NodeContext'))
        if vo:
            e['vo'] = vo
        if n['c'] in ('ActiveRoll', 'PassiveRoll'):
            e['roll'] = ' '.join(str(x) for x in (n['ability'], n['skill']) if x and x != 'None')
        if n['c'] == 'RollResult':
            e['roll'] = 'success' if n['success'] else 'failure'
        if n['children']:
            e['next'] = [num[c] for c in n['children'] if c in num]
        if n['jump'] in num:
            e['jump'] = num[n['jump']]
        if n['end']:
            e['end'] = True
        if raw:
            ph = raw['node_phase'].get(uid)
            if ph is not None and ph < len(raw['phases']):
                e['ph'] = ph
                e['dur'] = raw['phases'][ph][2]
                if ph in done_phases:
                    e['same_as'] = done_phases[ph]
                else:
                    done_phases[ph] = num[uid]
                    facts = phase_facts(raw, ph, labels, raw['name'], keep_sfx, num, locs)
                    if facts:
                        e['f'] = facts
        if raw_names:
            e['ed'] = {k: v for k, v in n['ed'].items() if v and k in ('Emotion', 'Attitude', 'AnimationTags', 'VFXTags', 'SFXTags', 'CinematicObjects', 'StateChangeTags', 'InternalNodeContext', 'logicalname')}
        out_nodes.append(e)
    res = {'d': name, 'file': os.path.relpath(path, EXTRACT).replace('\\', '/'), 'cat': dlg['category'],
           'auto': is_automated(name, dlg),
           'spk': {str(k): (v['en'] if v['en'] == v['es'] or not v['es'] else f"{v['en']} ({v['es']})")
                   for k, v in spk.items() if k != -666},
           'nodes': out_nodes}
    if raw:
        res['tl'] = raw['name']
        res['dur'] = raw['dur']
        used = set()
        for e in out_nodes:
            for kind, lst in e.get('f', {}).items():
                for x in lst:
                    if isinstance(x, list):
                        used.update(v for v in x if isinstance(v, str))
        res['actors'] = {lab: es_names.get(lab, '') for lab in dict.fromkeys(labels.values())
                         if lab in used and not lab.startswith('fx:')}
    return res


# --------------------------------------------------------------------------- printing

def fmt_facts(f, ind):
    lines = []
    t = lambda a, b=None: f'{a:.1f}' + (f'-{b:.1f}' if b is not None else '') + 's'
    for x in f.get('say', []):
        lines.append(f'{t(x[0], x[1])} voice: {x[2]}' + (f' (line of [{x[3]}])' if len(x) > 3 else ''))
    for x in f.get('shot', []):
        extra = (' on ' + x[3]) if len(x) > 3 else ''
        extra += (' from ' + x[4]) if len(x) > 4 else ''
        lines.append(f'{t(x[0], x[1])} shot {x[2]}{extra}')
    for x in f.get('anim', []):
        lines.append(f'{t(x[0], x[1])} {x[2]} anim {x[3]}')
    for x in f.get('emo', []):
        lines.append(f'{t(x[0])} {x[1]} looks {x[2]}')
    for x in f.get('pose', []):
        lines.append(f'{t(x[0])} {x[1]} pose {x[2]}')
    for x in f.get('look', []):
        lines.append(f'{t(x[0])} {x[1]} looks at {x[2]}')
    for k, word in (('vis', 'visible'), ('weapon', 'weapon')):
        for x in f.get(k, []):
            lines.append(f'{t(x[0])} {x[1]} {word}: {x[2]}')
    for x in f.get('armor', []):
        lines.append(f'{t(x[0])} {x[1]} armour hidden: {", ".join(x[2]) or "none"}')
    for x in f.get('splat', []):
        lines.append(f'{t(x[0])} {x[1]} {x[2]} {x[3]}')
    for x in f.get('shape', []):
        lines.append(f'{t(x[0])} {x[1]} turns into {x[2]}')
    for x in f.get('move', []):
        lines.append(f'{t(x[0], x[1])} {x[2]} moves {x[3]} m')
    for x in f.get('fade', []):
        lines.append(f'{t(x[0], x[1])} {x[2]} opacity {x[3]} -> {x[4]}')
    for x in f.get('fx', []):
        lines.append(f'{t(x[0])} effect {x[1]} {x[2]}' + (f' x{x[3]}' if len(x) > 3 else ''))
    for x in f.get('sfx', []):
        lines.append(f'{t(x[0])} sound {x[1]}' + (f' x{x[2]}' if len(x) > 2 else ''))
    for x in f.get('stage', []):
        lines.append(f'{t(x)} stage switch')
    for x in f.get('location', []):
        lines.append(f'{t(x[0])} location {x[1]}')
    for x in f.get('party', []):
        lines.append(f'{t(x[0])} party members {x[1]}')
    for x in f.get('speed', []):
        lines.append(f'{t(x[0])} play rate {x[1]}')
    return [ind + l for l in lines]


def print_dialog(res, out=sys.stdout):
    w = lambda s='': out.write(s + '\n')
    w(f"# {res['d']}  ({res['file']})")
    w(f"category: {res.get('cat')}  automated: {res.get('auto')}  timeline: {res.get('tl', '-')}  duration: {res.get('dur', '-')} s")
    w('speakers: ' + ', '.join(f'{k}={v}' for k, v in res['spk'].items()))
    if res.get('actors'):
        w('actors: ' + ', '.join(f'{k} ({v})' if v and v != k else k for k, v in res['actors'].items()))
    for e in res['nodes']:
        w()
        head = f"[{e['i']}] {e['c']}"
        if e.get('s'):
            head += f" - {e['s']}"
        if 'ph' in e:
            head += f"  (phase {e['ph']}, {e['dur']} s)"
        if e.get('end'):
            head += '  END'
        w(head)
        for k, label in (('en', 'EN'), ('es', 'ES'), ('note', 'cine notes'), ('vo', 'voice notes'), ('roll', 'roll')):
            if e.get(k):
                w(f'    {label}: {e[k]}')
        if 'alias' in e:
            w(f"    alias of [{e['alias']}]")
        if e.get('next'):
            w('    next: ' + ', '.join(f'[{x}]' for x in e['next']))
        if 'jump' in e:
            w(f"    jump to [{e['jump']}]")
        if e.get('ed'):
            w('    editor: ' + json.dumps(e['ed'], ensure_ascii=False))
        if 'same_as' in e:
            w(f"    (same timeline phase as [{e['same_as']}])")
        if e.get('f'):
            for l in fmt_facts(e['f'], '    | '):
                w(l)


# --------------------------------------------------------------------------- all

def _raw_worker(path):
    try:
        r = raw_timeline(path)
        return path, dict(r['census']), None
    except Exception as ex:   # keep going; report
        return path, None, repr(ex)


def run_all(json_out, workers, keep_sfx, include_automated=False):
    prepare()
    idx = index()
    files = dialog_files()
    # 1. raw facts for every timeline (parallel, cached)
    tl_paths = []
    for name, sf, _ in idx['timeline'].values():
        p = None
        rel = sf.rsplit('.', 1)[0] + '.lsj'
        for root in ('Gustav_timelines_lsj', 'Shared_timelines_lsj'):
            q = os.path.join(EXTRACT, root, rel)
            if os.path.exists(q):
                p = q
                break
        if p:
            tl_paths.append(p)
    tl_paths = sorted(set(tl_paths))
    census, census_tl, errors = collections.Counter(), collections.Counter(), []
    t0 = time.time()
    with Pool(workers) as pool:
        for i, (p, c, err) in enumerate(pool.imap_unordered(_raw_worker, tl_paths, chunksize=4)):
            if err:
                errors.append((p, err))
                continue
            census.update(c)
            census_tl.update(c.keys())
            if i % 1000 == 0:
                print(f'timelines {i}/{len(tl_paths)} {time.time() - t0:.0f} s', flush=True)
    # 2. every dialog that has a timeline
    out, stats = {}, collections.Counter()
    for name in sorted(files):
        path = files[name]
        try:
            res = build_dialog(name, path, keep_sfx=keep_sfx)
        except Exception as ex:
            errors.append((path, repr(ex)))
            continue
        stats['dialogs'] += 1
        if 'tl' not in res:
            continue
        stats['dialogs_with_timeline'] += 1
        if res.get('auto'):
            stats['automated_with_timeline'] += 1
            if not include_automated:
                continue
        stats['nodes'] += len(res['nodes'])
        stats['nodes_with_facts'] += sum(1 for n in res['nodes'] if n.get('f'))
        out[name] = res
    meta = {'generated': time.strftime('%Y-%m-%d %H:%M'), 'game_data': GAME_DATA, 'stats': dict(stats),
            'timelines_indexed': len(tl_paths), 'component_census': dict(census.most_common()),
            'component_timelines': dict(census_tl.most_common()), 'errors': errors[:50],
            'legend': {'times': 'seconds from the start of the node\'s timeline phase',
                       'say': '[t0,t1,actor,node i whose line it is]', 'shot': '[t0,t1,camera,on?,from?]', 'anim': '[t0,t1,actor,name]',
                       'emo': '[t,actor,emotion]', 'pose': '[t,actor,attitude pose]', 'look': '[t,actor,target]',
                       'vis/weapon': '[t,actor,show|hide]', 'armor': '[t,actor,hidden slots (hypothesis)]',
                       'splat': '[t,actor,Blood|Bruises|Dirt|Sweat (hypothesis),amount]', 'shape': '[t,actor,new form]',
                       'move': '[t0,t1,actor,metres]', 'fade': '[t0,t1,actor,opacity from,to]',
                       'fx': '[t,effect,on|off,count?]', 'sfx': '[t,sound event,count?]',
                       'stage': '[t] staging switch inside the phase', 'location': '[t,n] location n of this timeline (numbered by first use)', 'party': '[t,show|hide party]',
                       'speed': '[t,play rate]', 'same_as': 'node shares the timeline phase of node i'}}
    with open(json_out, 'w', encoding='utf-8') as f:
        json.dump({'meta': meta, 'dialogs': out}, f, ensure_ascii=False, separators=(',', ':'))
    with open(os.path.join(CACHE, 'last_all_meta.json'), 'w', encoding='utf-8') as f:
        json.dump(meta, f, ensure_ascii=False, indent=1)
    size = os.path.getsize(json_out)
    print(f'wrote {json_out}: {size / 1e6:.1f} MB, {len(out)} dialogs; stats {dict(stats)}; errors {len(errors)}')


def run_stats():
    """Coverage counts: dialogs, timelines, automated dialogs, text-less cinematic nodes."""
    idx = index()
    files = dialog_files()
    c = collections.Counter()
    kinds = collections.Counter()
    textless = collections.Counter()
    for name, path in files.items():
        dlg = read_dialog(path)
        tl = idx['timeline'].get(dlg['timeline']) if dlg['timeline'] else None
        has = bool(tl and any(os.path.exists(os.path.join(EXTRACT, r, tl[1].rsplit('.', 1)[0] + '.lsj'))
                              for r in ('Gustav_timelines_lsj', 'Shared_timelines_lsj')))
        m = re.search(r'_(AD|PAD|VB|OD|SD|CFM|CRD|COM|AOM|OOM)(_|$)', name)
        kind = m.group(1) if m else 'other'
        if name.startswith('BHVR_'):
            kind = 'BHVR'
        kinds[(kind, has)] += 1
        c['dialogs'] += 1
        c['with_timeline'] += has
        for n in dlg['nodes'].values():
            if n['c'] == 'TagCinematic':
                c['cinematic_nodes'] += 1
                if not n['texts']:
                    c['cinematic_nodes_no_text'] += 1
                    textless['with_timeline' if has else 'no_timeline'] += 1
    dlgbank = collections.Counter((bool(a), bool(e)) for _, _, a, e in idx['dialog'].values())
    print(json.dumps({'counts': c, 'textless_cinematic': textless,
                      'by_kind(kind,has_timeline)': {f'{k[0]},{k[1]}': v for k, v in sorted(kinds.items())},
                      'DialogBank(automated,EnableTimeline)': {f'{k[0]},{k[1]}': v for k, v in dlgbank.items()},
                      'timeline_bank': len(idx['timeline'])}, indent=1))
    mp = os.path.join(CACHE, 'last_all_meta.json')
    if os.path.exists(mp):
        meta = load_json(mp)
        print('last `all` run:', json.dumps(meta['stats']))
        print('component census (count, timelines):')
        for k, v in meta['component_census'].items():
            print(f'  {k:36s} {v:8d} {meta["component_timelines"].get(k, 0):6d}')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='cmd', required=True)
    p = sub.add_parser('prepare')
    p.add_argument('--reindex', action='store_true')
    s = sub.add_parser('show')
    s.add_argument('dialog')
    s.add_argument('--raw-names', action='store_true', help='add editor tags (Emotion, Attitude, logicalname...)')
    s.add_argument('--no-sfx', action='store_true')
    s.add_argument('--json', action='store_true', help='print the compact JSON instead of text')
    a = sub.add_parser('all')
    a.add_argument('--json', required=True)
    a.add_argument('--workers', type=int, default=max(1, (os.cpu_count() or 4) - 2))
    a.add_argument('--no-sfx', action='store_true')
    a.add_argument('--include-automated', action='store_true',
                   help='also export automated (ambient, camera-less) dialogs')
    sub.add_parser('stats')
    args = ap.parse_args()
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(encoding='utf-8')
    if args.cmd == 'prepare':
        prepare(force_index=args.reindex)
    elif args.cmd == 'show':
        prepare()
        files = dialog_files()
        name = args.dialog[:-4] if args.dialog.endswith('.lsj') else args.dialog
        if name not in files:
            cands = [n for n in files if name.lower() in n.lower()]
            sys.exit(f'no dialog {name}; similar: {", ".join(sorted(cands)[:20])}')
        res = build_dialog(name, files[name], raw_names=args.raw_names, keep_sfx=not args.no_sfx)
        if args.json:
            print(json.dumps(res, ensure_ascii=False, indent=1))
        else:
            print_dialog(res)
    elif args.cmd == 'all':
        run_all(args.json, args.workers, keep_sfx=not args.no_sfx, include_automated=args.include_automated)
    elif args.cmd == 'stats':
        prepare()
        run_stats()


if __name__ == '__main__':
    main()
