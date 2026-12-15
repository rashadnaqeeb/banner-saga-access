"""Read the games' data files: zlib-compressed AMF3 (.json.z, .z) and plain JSON.

  python3 -I scripts/amf.py <file> [path.to.key]   print a file (or part of it) as JSON

Used by the asset tools (scripts/assets.py); dev only.
"""
import json
import struct
import sys
import zlib


class Amf3:
    def __init__(self, data):
        self.d = data
        self.p = 0
        self.strings = []
        self.objects = []
        self.traits = []

    def u8(self):
        b = self.d[self.p]
        self.p += 1
        return b

    def u29(self):
        n = 0
        for i in range(4):
            b = self.u8()
            if i == 3:
                return (n << 8) | b
            n = (n << 7) | (b & 0x7F)
            if not b & 0x80:
                return n
        return n

    def string(self):
        h = self.u29()
        if not h & 1:
            return self.strings[h >> 1]
        n = h >> 1
        if n == 0:
            return ""
        s = self.d[self.p:self.p + n].decode("utf-8", "replace")
        self.p += n
        self.strings.append(s)
        return s

    def value(self):
        m = self.u8()
        if m in (0, 1):
            return None
        if m == 2:
            return False
        if m == 3:
            return True
        if m == 4:
            n = self.u29()
            return n - (1 << 29) if n & (1 << 28) else n
        if m == 5:
            v = struct.unpack(">d", self.d[self.p:self.p + 8])[0]
            self.p += 8
            return int(v) if v.is_integer() and abs(v) < 1e15 else v
        if m == 6:
            return self.string()
        if m in (7, 11):  # XMLDocument, XML
            h = self.u29()
            if not h & 1:
                return self.objects[h >> 1]
            s = self.d[self.p:self.p + (h >> 1)].decode("utf-8", "replace")
            self.p += h >> 1
            self.objects.append(s)
            return s
        if m == 8:  # Date
            h = self.u29()
            if not h & 1:
                return self.objects[h >> 1]
            v = struct.unpack(">d", self.d[self.p:self.p + 8])[0]
            self.p += 8
            self.objects.append(v)
            return v
        if m == 9:
            h = self.u29()
            if not h & 1:
                return self.objects[h >> 1]
            n = h >> 1
            assoc = {}
            arr = []
            self.objects.append(arr)
            idx = len(self.objects) - 1
            while True:
                k = self.string()
                if k == "":
                    break
                assoc[k] = self.value()
            for _ in range(n):
                arr.append(self.value())
            if assoc:
                assoc.update({str(i): v for i, v in enumerate(arr)})
                self.objects[idx] = assoc
                return assoc
            return arr
        if m == 10:
            h = self.u29()
            if not h & 1:
                return self.objects[h >> 1]
            if not h & 2:
                t = self.traits[h >> 2]
            else:
                ext = bool(h & 4)
                dyn = bool(h & 8)
                n = h >> 4
                cls = self.string()
                names = [self.string() for _ in range(n)]
                t = (cls, ext, dyn, names)
                self.traits.append(t)
            cls, ext, dyn, names = t
            o = {}
            self.objects.append(o)
            if ext:
                raise ValueError("externalizable object " + cls)
            for k in names:
                o[k] = self.value()
            if dyn:
                while True:
                    k = self.string()
                    if k == "":
                        break
                    o[k] = self.value()
            return o
        if m == 12:  # ByteArray
            h = self.u29()
            if not h & 1:
                return self.objects[h >> 1]
            b = self.d[self.p:self.p + (h >> 1)]
            self.p += h >> 1
            self.objects.append(b)
            return b
        if m in (13, 14, 15):  # vectors
            h = self.u29()
            if not h & 1:
                return self.objects[h >> 1]
            n = h >> 1
            self.u8()
            out = []
            self.objects.append(out)
            if m == 13:
                for _ in range(n):
                    out.append(struct.unpack(">i", self.d[self.p:self.p + 4])[0]); self.p += 4
            elif m == 14:
                for _ in range(n):
                    out.append(struct.unpack(">I", self.d[self.p:self.p + 4])[0]); self.p += 4
            else:
                for _ in range(n):
                    out.append(struct.unpack(">d", self.d[self.p:self.p + 8])[0]); self.p += 8
            return out
        if m == 16:
            h = self.u29()
            if not h & 1:
                return self.objects[h >> 1]
            n = h >> 1
            self.u8()
            self.string()
            out = []
            self.objects.append(out)
            for _ in range(n):
                out.append(self.value())
            return out
        if m == 17:  # Dictionary
            h = self.u29()
            if not h & 1:
                return self.objects[h >> 1]
            n = h >> 1
            self.u8()
            out = {}
            self.objects.append(out)
            for _ in range(n):
                k = self.value()
                out[str(k)] = self.value()
            return out
        raise ValueError("AMF3 marker %d at %d" % (m, self.p - 1))


def load(path):
    with open(path, "rb") as f:
        data = f.read()
    if path.endswith(".z"):
        data = zlib.decompress(data)
    if data[:1] in (b"{", b"["):
        return json.loads(data.decode("utf-8"))
    return Amf3(data).value()


def default(o):
    if isinstance(o, (bytes, bytearray)):
        return "<%d bytes>" % len(o)
    return str(o)


if __name__ == "__main__":
    obj = load(sys.argv[1])
    for k in (sys.argv[2].split(".") if len(sys.argv) > 2 else []):
        obj = obj[int(k)] if isinstance(obj, list) else obj[k]
    json.dump(obj, sys.stdout, indent=1, default=default, ensure_ascii=False)
    print()
