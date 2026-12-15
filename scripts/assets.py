"""Look at the games' art, to write the descriptions in assets/locale/en/saga<n>.json.

  python3 -I scripts/assets.py scenes <game>                      every scene id, by folder
  python3 -I scripts/assets.py scene <game> <scene id> <out.png> [width]
        the whole scene, every layer at its place (camera centred, no parallax),
        with its clickables, Talk anchors and conditional layers listed
  python3 -I scripts/assets.py road <game> <scene id>             a travel scene's road: its length
        and locations (close_* stops, depart_* restarts, vo_*, pop_* ...)
  python3 -I scripts/assets.py view <game> <scene id> <out.png> <position> [width]
        a travel scene as the camera sees it with the caravan at that road
        position (the camera on the road, each layer shifted for parallax)
  python3 -I scripts/assets.py portrait <game> <entity or class id> <out.png>
        a character's portrait: its cast appearance, else its class's
  python3 -I scripts/assets.py path <game> <scene id>             the scene file's path

Games are 1, 2 and 3. The Steam install is found as build.py finds it; set
BSA_ASSETS_<n> to a game's assets folder to override. Dev only.
"""
import glob
import json
import math
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import amf  # noqa: E402
import clips  # noqa: E402

FOLDERS = {1: "tbs", 2: "tbs2", 3: "tbs3"}


def assets(n):
    env = os.environ.get(f"BSA_ASSETS_{n}")
    if env:
        return env
    return os.path.expanduser(f"~/Library/Application Support/Steam/steamapps/common/{FOLDERS[n]}/assets")


def scene_files(n):
    root = assets(n)
    out = {}
    for f in glob.glob(os.path.join(root, f"saga{n}*", "scene", "**", "*.json.z"), recursive=True):
        sid = os.path.basename(f)[:-len(".json.z")]
        out.setdefault(sid, f)
    return out


def find_scene(n, sid):
    if sid.endswith(".json.z") and os.path.exists(sid):
        return sid
    if "/" in sid:
        return os.path.join(assets(n), sid)
    files = scene_files(n)
    if sid not in files:
        sys.exit(f"no scene {sid} in game {n}")
    return files[sid]


_clip_cache = {}


def clip_image(n, url):
    """A clip url (dir/name.anim/clip.clip) rendered at frame 0: (image, origin x, origin y)."""
    folder, clip = url.rsplit("/", 1)
    path = os.path.join(assets(n), folder + "s")  # x.anim/ -> x.anims? no: x.anim.clips
    path = os.path.join(assets(n), folder + ".clips")
    if not os.path.exists(path):
        return None, 0, 0
    if path not in _clip_cache:
        try:
            _clip_cache[path] = clips.load(path)
        except Exception as e:  # noqa: BLE001
            print("clip failed", url, e)
            _clip_cache[path] = []
    cs = _clip_cache[path]
    if not cs:
        return None, 0, 0
    cid = os.path.splitext(clip)[0]
    return clips.render(cs, cid, 0, assets(n))


def bitmap(n, rel):
    path = os.path.join(assets(n), rel)
    if not os.path.exists(path):
        return None
    try:
        return Image.open(path).convert("RGBA")
    except Exception:  # noqa: BLE001
        return None


def layer_sprites(n, scene, cam_x=None, cam_y=0, view_w=None, view_h=None):
    """(image, x, y, layer, sprite) for every sprite drawn, in drawing order.

    Without a camera, every layer sits at its own offset (camera at 0, 0, which
    is where the scene's coordinates put no parallax shift). With one, each
    layer moves by cam * (1 - speed) the way the game's parallax does.
    """
    out = []
    groups = set()
    for layer in scene.get("landscape", {}).get("layers", []):
        g = layer.get("randomGroup")
        if g:
            if g in groups:
                continue
            groups.add(g)
        lo = layer.get("offset") or {"x": 0, "y": 0}
        speed = layer.get("speed", 1) or 0
        shift_x = (cam_x or 0) * (1 - speed) if cam_x is not None else 0
        shift_y = cam_y * (1 - speed) if cam_x is not None else 0
        for s in layer.get("layerSprites") or []:
            if s.get("visible") is False:
                continue
            # click_* art is the hover highlight of a clickable, not scenery.
            if s.get("nameId", "").startswith("click_") or s.get("hover") is True:
                continue
            langs = s.get("langs")
            if langs and "en" not in str(langs).replace("!en", "").split(",") and not str(langs).startswith("!"):
                continue
            so = s.get("offset") or {"x": 0, "y": 0}
            sc = s.get("scale") or {"x": 1, "y": 1}
            img = None
            ox = oy = 0
            if s.get("bmp"):
                img = bitmap(n, s["bmp"])
            elif s.get("anim"):
                img, ox, oy = clip_image(n, s["anim"])
                if img is not None:
                    ox, oy = -ox, -oy
            if img is None:
                continue
            if sc.get("x", 1) != 1 or sc.get("y", 1) != 1:
                w = max(1, round(img.width * abs(sc.get("x", 1))))
                h = max(1, round(img.height * abs(sc.get("y", 1))))
                img = img.resize((w, h))
                if sc.get("x", 1) < 0:
                    img = img.transpose(Image.FLIP_LEFT_RIGHT)
                if sc.get("y", 1) < 0:
                    img = img.transpose(Image.FLIP_TOP_BOTTOM)
                ox *= sc.get("x", 1)
                oy *= sc.get("y", 1)
            if s.get("rotation"):
                img = img.rotate(-s["rotation"], expand=True)
            x = lo["x"] + so["x"] + ox + shift_x
            y = lo["y"] + so["y"] + oy + shift_y
            out.append((img, x, y, layer, s))
    return out


def compose(sprites, box=None):
    if not sprites:
        return Image.new("RGBA", (16, 16))
    if box is None:
        x0 = min(x for _, x, _, _, _ in sprites)
        y0 = min(y for _, _, y, _, _ in sprites)
        x1 = max(x + i.width for i, x, _, _, _ in sprites)
        y1 = max(y + i.height for i, _, y, _, _ in sprites)
    else:
        x0, y0, x1, y1 = box
    w, h = int(math.ceil(x1 - x0)), int(math.ceil(y1 - y0))
    scale = 1.0
    if w * h > 60_000_000:
        scale = math.sqrt(60_000_000 / (w * h))
    out = Image.new("RGBA", (max(1, int(w * scale)), max(1, int(h * scale))), (0, 0, 0, 255))
    for img, x, y, layer, s in sprites:
        if s.get("blendMode") in ("add", "screen"):
            continue
        if scale != 1.0:
            img = img.resize((max(1, int(img.width * scale)), max(1, int(img.height * scale))))
        out.alpha_composite(img, (int((x - x0) * scale), int((y - y0) * scale))) if (x - x0) >= 0 and (y - y0) >= 0 else \
            paste_clipped(out, img, int((x - x0) * scale), int((y - y0) * scale))
    return out


def paste_clipped(out, img, x, y):
    cx, cy = max(0, -x), max(0, -y)
    if cx >= img.width or cy >= img.height:
        return
    img = img.crop((cx, cy, img.width, img.height))
    out.alpha_composite(img, (max(0, x), max(0, y)))


def shrink(img, width):
    if img.width > width:
        img = img.resize((width, max(1, round(img.height * width / img.width))))
    return img


def describe_scene(scene):
    """What a describer should know: clickables, Talk anchors, conditional layers."""
    lines = []
    for layer in scene.get("landscape", {}).get("layers", []):
        cond = {k: layer[k] for k in ("ifCondition", "randomGroup", "requireLayer", "includeLayer") if layer.get(k)}
        if cond:
            lines.append(f"layer {layer.get('nameId')} {json.dumps(cond)}")
        for s in layer.get("layerSprites") or []:
            if s.get("clickable") or s.get("nameId", "").startswith(("click_", "talk_")):
                lines.append(f"clickable {s.get('nameId')} {s.get('tooltip', '')}")
            elif s.get("ifCondition"):
                lines.append(f"sprite {s.get('nameId')} if {s.get('ifCondition')}")
    return lines


def cmd_scenes(n):
    files = scene_files(n)
    for sid, f in sorted(files.items(), key=lambda kv: kv[1]):
        print(os.path.relpath(f, assets(n)))


def cmd_scene(n, sid, out, width="2400"):
    scene = amf.load(find_scene(n, sid))
    b = scene.get("landscape", {}).get("boundary")
    box = (b["x"], b["y"], b["x"] + b["width"], b["y"] + b["height"]) if b else None
    img = compose(layer_sprites(n, scene), box)
    shrink(img, int(width)).convert("RGB").save(out)
    print(out, img.size)
    for line in describe_scene(scene):
        print(line)


def road(scene):
    t = scene.get("landscape", {}).get("travels") or []
    return t[0] if t else None


def road_point(travel, position):
    """The road's point at a distance along it, from its second point (the first
    and last only shape the curve), along the chords the game measures."""
    pts = [tuple(float(v) for v in p.split()) for p in travel["splinex"]]
    left = position
    for i in range(1, len(pts) - 2):
        a, b = pts[i], pts[i + 1]
        d = math.dist(a, b)
        if left <= d or i == len(pts) - 3:
            f = 0 if d == 0 else max(0.0, min(1.0, left / d))
            return a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f
        left -= d
    return pts[1]


def road_length(travel):
    pts = [tuple(float(v) for v in p.split()) for p in travel["splinex"]]
    return sum(math.dist(pts[i], pts[i + 1]) for i in range(1, len(pts) - 2))


def cmd_road(n, sid):
    scene = amf.load(find_scene(n, sid))
    t = road(scene)
    if not t:
        sys.exit("not a travel scene")
    pts = [tuple(float(v) for v in p.split()) for p in t["splinex"]]
    print(f"length {road_length(t):.0f}, runs {'left to right' if pts[-1][0] > pts[0][0] else 'right to left'}")
    for loc in sorted(t.get("locations") or [], key=lambda l: l.get("position", 0)):
        print(f"{loc.get('position'):>7} {loc.get('id')}")


def cmd_view(n, sid, out, position, width="1600"):
    scene = amf.load(find_scene(n, sid))
    t = road(scene)
    if t:
        cx, cy = road_point(t, float(position))
    else:
        cx, cy = float(position), 0.0
    vw = scene.get("cameraMaxWidth") or 2731
    vh = scene.get("cameraMaxHeight") or 1536
    # The camera stays inside the scene's boundary (BoundedCamera).
    b = scene.get("landscape", {}).get("boundary")
    if b:
        cx = min(max(cx, b["x"] + vw / 2), b["x"] + b["width"] - vw / 2)
        cy = min(max(cy, b["y"] + vh / 2), b["y"] + b["height"] - vh / 2)
    sprites = layer_sprites(n, scene, cam_x=cx, cam_y=cy)
    img = compose(sprites, (cx - vw / 2, cy - vh / 2, cx + vw / 2, cy + vh / 2))
    shrink(img, int(width)).convert("RGB").save(out)
    print(out, f"camera {cx:.0f},{cy:.0f}")


def portrait_url(n, who):
    cast = []
    for f in glob.glob(os.path.join(assets(n), f"saga{n}*", "cast*.json.z")):
        cast += amf.load(f)["defs"]
    classes = amf.load(os.path.join(assets(n), "common", "character", "character_classes.json.z"))["classes"]
    by_class = {c["id"]: c for c in classes}
    ent = next((d for d in cast if d["id"] == who), None)
    if ent:
        if ent.get("appearance") and ent["appearance"].get("portrait"):
            return ent["appearance"]["portrait"]
        cls = by_class.get(ent.get("entityClass"))
        idx = ent.get("appearance_index", 0)
    else:
        cls = by_class.get(who)
        idx = 0
    if not cls or not cls.get("appearances"):
        return None
    apps = cls["appearances"]
    return apps[min(idx, len(apps) - 1)].get("portrait")


def cmd_portrait(n, who, out):
    url = portrait_url(n, who)
    if not url:
        sys.exit(f"no portrait for {who}")
    folder, clip = url.rsplit("/", 1)
    path = os.path.join(assets(n), folder + ".clips")
    cs = clips.load(path)
    img, _, _ = clips.render(cs, os.path.splitext(clip)[0], 0, assets(n))
    bg = Image.new("RGBA", img.size, (128, 128, 128, 255))
    bg.alpha_composite(img)
    shrink(bg, 900).convert("RGB").save(out)
    print(out, url)


def cmd_path(n, sid):
    print(find_scene(n, sid))


COMMANDS = {"scenes": cmd_scenes, "scene": cmd_scene, "road": cmd_road, "view": cmd_view, "portrait": cmd_portrait, "path": cmd_path}

if __name__ == "__main__":
    if len(sys.argv) < 3 or sys.argv[1] not in COMMANDS:
        sys.exit(__doc__)
    COMMANDS[sys.argv[1]](int(sys.argv[2]), *sys.argv[3:])
