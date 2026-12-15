"""Read a game's story: its conversations and where its happenings lead, to write
descriptions that know where in the story they come.

  python3 -I scripts/story.py convo <game> <convo file or name>    one conversation, as a script
  python3 -I scripts/story.py part <game> <part folder>            every conversation in a part (part8 ...)
  python3 -I scripts/story.py flow <game> [filter]                 every happening's scenes, battles,
                                                                    conversations and videos, in file order
  python3 -I scripts/story.py name <game> <token>                  a string from the game's English tables

Conversations are engine.saga.convo.def.ConvoDef.readBytes: nodes with a
speaker, text, options and links. Speakers are named by the ENTITY table
(ent_<id>). Dev only.
"""
import glob
import json
import os
import re
import struct
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import amf  # noqa: E402
from assets import assets  # noqa: E402


class R:
    def __init__(self, d):
        self.d = d
        self.p = 0

    def i32(self):
        v = struct.unpack_from(">i", self.d, self.p)[0]
        self.p += 4
        return v

    def i8(self):
        v = struct.unpack_from(">b", self.d, self.p)[0]
        self.p += 1
        return v

    def u8(self):
        v = self.d[self.p]
        self.p += 1
        return v

    def utf(self):
        n = struct.unpack_from(">H", self.d, self.p)[0]
        self.p += 2
        s = self.d[self.p:self.p + n].decode("utf-8", "replace")
        self.p += n
        return s


def conditions(r):
    r.i32()
    out = []
    for _ in range(2):
        n = r.i32()
        out.append([r.utf() for _ in range(n)])
    return out


def link(r):
    f = r.i8()
    path = r.utf() if f & 2 else None
    cond = conditions(r) if f & 1 else None
    return path, cond


def flags(r):
    out = []
    for _ in range(r.i8()):
        r.i32()
        out.append(r.utf())
    return out


def read_convo(path):
    with open(path, "rb") as f:
        d = f.read()
    try:
        d = zlib.decompress(d)
    except zlib.error:
        pass
    r = R(d)
    r.i32()
    n = r.i32()
    initial = r.utf()
    r.utf()
    nodes = []
    for _ in range(n):
        bits = r.i32()
        node = {"id": r.utf(), "text": r.utf()}
        if bits & 1:
            node["speaker"] = r.utf()
        if bits & 2:
            node["camera"] = r.utf()
        if bits & 4:
            node["link"] = link(r)
        opts = []
        for _ in range(r.i8()):
            of = r.i8()
            o = {"text": r.utf()}
            if of & 1:
                o["link"] = link(r)
            r.u8()
            if of & 2:
                o["flags"] = flags(r)
            opts.append(o)
        node["options"] = opts
        node["flags"] = flags(r)
        flags(r)
        r.i8()
        if bits & 8:
            r.utf()
        r.i32()
        if bits & 16:
            r.utf()
        r.i8()
        if bits & 32:
            node["conditions"] = conditions(r)
        nodes.append(node)
    speakers = [r.utf() for _ in range(r.i8())]
    marks = []
    for _ in range(4):
        marks.append([r.utf() for _ in range(r.i8())])
    return {"initial": initial, "nodes": nodes, "speakers": speakers, "marks": marks}


_strings = {}


def strings(n):
    if n in _strings:
        return _strings[n]
    table = {}
    for f in glob.glob(os.path.join(assets(n), "common", "locale", "en", "*.json.z")) + \
            glob.glob(os.path.join(assets(n), f"saga{n}*", "locale", "en", "*.json.z")):
        try:
            d = amf.load(f)
        except Exception:  # noqa: BLE001
            continue
        flatten(d, table)
    _strings[n] = table
    return table


def flatten(d, table):
    if isinstance(d, dict):
        for k, v in d.items():
            if isinstance(v, str):
                table.setdefault(k, v)
            else:
                flatten(v, table)
    elif isinstance(d, list):
        for v in d:
            flatten(v, table)


def plain(s):
    s = re.sub(r"<[^>]+>", "", s or "")
    return s.replace("\r", " ").replace("\n", " ").strip()


def speaker_name(n, sid):
    if not sid:
        return ""
    t = strings(n)
    return plain(t.get("ent_" + sid) or t.get(sid)) or sid


def print_convo(n, path):
    """The script in reading order: from the first node along its links,
    each option's branch after it; nodes no link reaches come last."""
    c = read_convo(path)
    marks = ["/".join(m) for m in c["marks"]]
    print(f"## {os.path.relpath(path, assets(n))}   stage marks: {marks}")
    by_id = {node["id"]: node for node in c["nodes"]}
    seen = set()

    def target(lk):
        return lk[0] if lk and lk[0] in by_id else None

    def walk(nid, depth):
        while nid and nid not in seen:
            node = by_id[nid]
            seen.add(nid)
            pad = "  " * depth
            who = speaker_name(n, node.get("speaker"))
            text = plain(node["text"])
            cond = node.get("conditions")
            cs = f"  [if {cond[1]} not {cond[0]}]" if cond and (cond[0] or cond[1]) else ""
            if text:
                print(f"{pad}{who + ': ' if who else ''}{text}{cs}")
            if node["options"]:
                for o in node["options"]:
                    print(f"{pad}  > {plain(o['text'])}")
                    walk(target(o.get("link")), depth + 2)
                return
            nid = target(node.get("link"))

    walk(c["initial"] if c["initial"] in by_id else (c["nodes"][0]["id"] if c["nodes"] else None), 0)
    rest = [node["id"] for node in c["nodes"] if node["id"] not in seen]
    for nid in rest:
        walk(nid, 0)
    print()


def find_convo(n, name):
    if os.path.exists(name):
        return name
    if os.path.exists(os.path.join(assets(n), name)):
        return os.path.join(assets(n), name)
    exact = glob.glob(os.path.join(assets(n), f"saga{n}*", "convo", "**", name + ".json.z"), recursive=True)
    if exact:
        return exact[0]
    hits = glob.glob(os.path.join(assets(n), f"saga{n}*", "convo", "**", name + "*.json.z"), recursive=True)
    if not hits:
        sys.exit("no convo " + name)
    return hits[0]


def cmd_convo(n, name):
    print_convo(n, find_convo(n, name))


def cmd_part(n, part):
    for f in sorted(glob.glob(os.path.join(assets(n), f"saga{n}*", "convo", part, "*.json.z"))):
        try:
            print_convo(n, f)
        except Exception as e:  # noqa: BLE001
            print("## failed", f, e)


KEEP = {"TRAVEL", "SCENE", "BATTLE", "CONVO", "POPUP", "VIDEO", "CAMP", "MAP", "WAR", "MARKET", "FLASH", "CHAPTER",
        "CARAVAN", "PARTY_ADD", "PARTY_REMOVE", "ROSTER_ADD", "ROSTER_REMOVE", "HAPPENING", "CAMERA_SPLINE", "ANIM_PLAY",
        "SPEAK", "SOUND_PLAY", "MUSIC_ONESHOT", "WAIT", "BATTLE_HALT", "PAGE", "GUIPAGE"}


def action_line(a):
    t = a.get("type", "")
    keys = ("scene", "convo", "happening", "id", "bmp", "url", "battle_scene", "board", "msg", "speaker", "caravan",
            "varname", "time", "character", "anchor")
    parts = [f"{k}={a[k]}" for k in keys if a.get(k) not in (None, "", False)]
    return t + " " + " ".join(str(p) for p in parts)


def cmd_flow(n, filt=None):
    saga = amf.load(glob.glob(os.path.join(assets(n), f"saga{n}", f"saga{n}.json.z"))[0])
    sources = [("saga", saga.get("happenings") or [])]
    for f in sorted(glob.glob(os.path.join(assets(n), f"saga{n}*", "scene", "**", "*.json.z"), recursive=True)):
        if f.endswith(".audio.json.z"):
            continue
        try:
            d = amf.load(f)
        except Exception:  # noqa: BLE001
            continue
        if d.get("happenings"):
            sources.append((os.path.relpath(f, assets(n)), d["happenings"]))
    for src, hs in sources:
        printed = False
        for h in hs:
            lines = [action_line(a) for a in h.get("actions") or [] if a.get("type") in KEEP]
            if filt and not any(filt in l for l in lines) and filt not in h.get("id", "") and filt not in src:
                continue
            if not lines:
                continue
            if not printed:
                print("##", src)
                printed = True
            print("  " + h.get("id", "?") + (" (auto)" if h.get("automatic") else ""))
            for l in lines:
                print("    " + l)


def cmd_name(n, token):
    print(strings(n).get(token))


COMMANDS = {"convo": cmd_convo, "part": cmd_part, "flow": cmd_flow, "name": cmd_name}

if __name__ == "__main__":
    if len(sys.argv) < 3 or sys.argv[1] not in COMMANDS:
        sys.exit(__doc__)
    COMMANDS[sys.argv[1]](int(sys.argv[2]), *sys.argv[3:])
