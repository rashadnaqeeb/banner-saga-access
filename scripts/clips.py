"""Decode the games' .clips animation files (portraits, unit sprites, scene animations).

  python3 -I scripts/clips.py <file.clips>                       list the clips and their frames
  python3 -I scripts/clips.py <file.clips> <out.png> [clip] [frame]  render one frame

A .clips file is zlib-compressed: an optional cache key, then clips one
after another. Each clip is a header (engine.anim.def.AnimClipDef.readBytes:
id, url, flags, frames with bounds and child placements) followed by its
frames' sheets, each zlib ARGB pixels (or a PNG when the clip says so) at the
frame's sheetBufferPosition from the end of the header. A frame draws its
sheet at its bound's top left; child clips (eyes, mouths, props) are
other clips placed per frame. Dev only.
"""
import io
import os
import struct
import sys
import zlib

from PIL import Image


class Reader:
    def __init__(self, data, pos=0):
        self.d = data
        self.p = pos

    def take(self, fmt):
        v = struct.unpack_from(">" + fmt, self.d, self.p)
        self.p += struct.calcsize(">" + fmt)
        return v[0] if len(v) == 1 else v

    def utf(self):
        n = self.take("H")
        s = self.d[self.p:self.p + n].decode("utf-8", "replace")
        self.p += n
        return s


def read_clip(r):
    start = r.p
    c = {"id": r.utf(), "url": r.utf()}
    flags = r.take("B")
    c["looping"] = bool(flags & 1)
    c["has_sheet"] = bool(flags & 2)
    c["png"] = bool(flags & 8)
    c["scale"] = r.take("f") if flags & 0x10 else 1.0
    c["offset_x"] = r.take("f") if flags & 0x20 else 0.0
    c["offset_y"] = r.take("f") if flags & 0x40 else 0.0
    if flags & 0x80:
        r.take("f")
    c["num_frames"] = r.take("H")
    c["fps"] = r.take("B")
    # AnimFrames.readBytes
    ff = r.take("B")
    if ff & 4:
        r.take("f")
    c["events"] = []
    if ff & 1:
        for _ in range(r.take("B")):
            c["events"].append((r.utf(), r.take("H")))
    c["children"] = []
    if ff & 2:
        for _ in range(r.take("B")):
            c["children"].append({"url": r.utf(), "name": r.utf(), "class": r.utf(), "index": r.take("B"),
                                  "front": bool(r.take("B")), "start": r.take("h")})
    frames = []
    for i in range(r.take("H")):
        f = {"num": r.take("h")}
        frames.append(f)
        if f["num"] != i:
            continue  # same as an earlier frame
        fl = r.take("B")
        f["shared"] = bool(fl & 2)
        if fl & 0x10:
            r.take("f")
        if fl & 1:
            f["offset"] = r.take("ff")
        f["orig"] = r.take("H")
        if f["shared"]:
            f["shared_from"] = r.take("H")
        elif fl & 8:
            f["sheet_pos"] = r.take("I")
            f["sheet_size"] = r.take("i")
            f["sheet_w"] = r.take("H")
            f["sheet_h"] = r.take("H")
        f["bound"] = r.take("ffff")
        if fl & 4:
            f["children"] = {}
            for _ in range(r.take("B")):
                ch = {"index": r.take("B"), "num": r.take("h")}
                if ch["num"] < 0:
                    cf = r.take("B")
                    ch["pos"] = r.take("ff") if cf & 1 else None
                    ch["scale"] = r.take("ff") if cf & 2 else None
                    ch["rot"] = r.take("f") if cf & 4 else 0
                    ch["alpha"] = r.take("f") if cf & 8 else 1
                    ch["blend"] = r.utf() if cf & 0x10 else None
                    ch["visible"] = bool(cf & 0x20)
                    ch["color"] = r.take("I") if cf & 0x40 else None
                    ch["matrix"] = r.take("ffffff") if cf & 0x80 else None
                f["children"][ch["index"]] = ch
    c["frames"] = frames
    c["base"] = r.p
    # Sheets follow the header; the next clip starts after the last one.
    end = r.p
    for f in frames:
        if "sheet_pos" in f:
            end = max(end, r.p + f["sheet_pos"] + f["sheet_size"])
    r.p = end
    return c


def load(path):
    with open(path, "rb") as fh:
        data = fh.read()
    try:
        data = zlib.decompress(data)
    except zlib.error:
        pass
    r = Reader(data)
    clips = []
    while r.p < len(data):
        clips.append(read_clip(r))
    for c in clips:
        c["data"] = data
    return clips


def frame_image(c, i):
    """The sheet of frame i as an RGBA image and its top left, or (None, None)."""
    frames = c["frames"]
    if not frames:
        return None, None
    f = frames[min(i, len(frames) - 1)]
    # A frame repeating an earlier one points at it by number.
    seen = 0
    while ("shared_from" in f or f["num"] != frames.index(f)) and seen < 10:
        f = frames[f["shared_from"]] if "shared_from" in f else frames[f["num"]]
        seen += 1
    if "sheet_pos" not in f:
        return None, f.get("bound")
    raw = c["data"][c["base"] + f["sheet_pos"]:c["base"] + f["sheet_pos"] + f["sheet_size"]]
    if c["png"]:
        img = Image.open(io.BytesIO(raw)).convert("RGBA")
    else:
        px = zlib.decompress(raw)
        img = Image.frombytes("RGBA", (f["sheet_w"], f["sheet_h"]), px, "raw", "ARGB")
    b = f["bound"]
    if img.size != (round(b[2]), round(b[3])) and b[2] > 0 and b[3] > 0:
        img = img.resize((max(1, round(b[2])), max(1, round(b[3]))))
    return img, b


def transform(img, ox, oy, a, b, c, d):
    """An image whose origin is at (ox, oy), under the linear part of a
    placement, as (image, new origin x, new origin y)."""
    corners = [(x - ox, y - oy) for x, y in ((0, 0), (img.width, 0), (0, img.height), (img.width, img.height))]
    pts = [(a * x + c * y, b * x + d * y) for x, y in corners]
    x0, y0 = min(q[0] for q in pts), min(q[1] for q in pts)
    x1, y1 = max(q[0] for q in pts), max(q[1] for q in pts)
    det = a * d - b * c
    if abs(det) < 1e-9:
        return img, ox, oy
    # Output pixel (X, Y) is the point (X + x0, Y + y0); back to the source.
    ia, ib, ic, id_ = d / det, -b / det, -c / det, a / det
    coeffs = (ia, ic, ia * x0 + ic * y0 + ox, ib, id_, ib * x0 + id_ * y0 + oy)
    out = img.transform((max(1, round(x1 - x0)), max(1, round(y1 - y0))), Image.AFFINE, coeffs, Image.BILINEAR)
    return out, -x0, -y0


def render(clips, clip=None, frame=0, root=None):
    """One frame of a clip with its children, as (image, origin x, origin y)."""
    by_id = {c["id"]: c for c in clips}
    c = by_id.get(clip) if clip else clips[0]
    if c is None:
        c = next((x for x in clips if clip in x["id"]), clips[0])
    layers = []  # (image, x, y)
    img, b = frame_image(c, frame)
    f = c["frames"][min(frame, len(c["frames"]) - 1)] if c["frames"] else {}
    placed = f.get("children") or {}
    back, front = [], []
    # Some files number the placements from 0 but the children from 1; then
    # placements go to the children by position.
    by_position = not set(placed) <= {ch["index"] for ch in c["children"]}
    for n, ch in enumerate(c["children"]):
        p = placed.get(n if by_position else ch["index"])
        if p is None or (p.get("num", -1) < 0 and not p.get("visible", True)):
            continue
        sub = by_id.get(ch["name"]) or by_id.get(os.path.splitext(os.path.basename(ch["url"]))[0])
        if sub is None and root and ch["url"]:
            path = os.path.join(root, ch["url"])
            if os.path.exists(path):
                sub_clips = load(path)
                sub = sub_clips[0] if sub_clips else None
        if sub is None or sub is c:
            continue
        si, sx, sy = render([sub] + [x for x in clips if x is not sub], sub["id"], max(0, frame - max(0, ch["start"])), root)
        if si is None:
            continue
        pos = p.get("pos") or (0, 0)
        # The placement as a full affine matrix (a, b, c, d, tx, ty), as Flash
        # has it: mirrored and rotated children need all of it.
        m = p.get("matrix")
        if m:
            ma, mb, mc, md, tx, ty = m[0], m[1], m[2], m[3], m[4], m[5]
        else:
            sc = p.get("scale") or (1, 1)
            ma, mb, mc, md, tx, ty = sc[0], 0, 0, sc[1], pos[0], pos[1]
        if (ma, mb, mc, md) != (1, 0, 0, 1):
            si, sx, sy = transform(si, sx, sy, ma, mb, mc, md)
        pos = (tx, ty)
        if p.get("alpha", 1) < 1:
            a = si.getchannel("A").point(lambda v: int(v * p["alpha"]))
            si.putalpha(a)
        (front if ch["front"] else back).append((si, pos[0] - sx, pos[1] - sy))
    if img is not None:
        layers = back + [(img, b[0], b[1])] + front
    else:
        layers = back + front
    if not layers:
        return None, 0, 0
    x0 = min(l[1] for l in layers)
    y0 = min(l[2] for l in layers)
    x1 = max(l[1] + l[0].width for l in layers)
    y1 = max(l[2] + l[0].height for l in layers)
    out = Image.new("RGBA", (max(1, round(x1 - x0)), max(1, round(y1 - y0))))
    for im, x, y in layers:
        out.alpha_composite(im, (round(x - x0), round(y - y0)))
    return out, -x0, -y0


if __name__ == "__main__":
    path = sys.argv[1]
    clips = load(path)
    if len(sys.argv) < 3:
        for c in clips:
            print(c["id"], c["url"], len(c["frames"]), "frames", "children:", [ch["name"] for ch in c["children"]])
        sys.exit()
    root = path.split("/assets/")[0] + "/assets" if "/assets/" in path else None
    img, _, _ = render(clips, sys.argv[3] if len(sys.argv) > 3 else None, int(sys.argv[4]) if len(sys.argv) > 4 else 0, root)
    img.save(sys.argv[2])
    print(sys.argv[2], img.size)
