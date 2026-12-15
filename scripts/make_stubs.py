"""Turn FFDec's decompiled ActionScript into compile-only stubs.

The mod is compiled against the game's classes, but the game's own SWF can't
be used as a library (the Royale compiler resolves none of its definitions),
and the decompiled source doesn't compile as-is (asset embeds, decompiler
control-flow artifacts, domain-memory opcodes). Every one of those problems is
inside a method body or an [Embed] tag, so this keeps every declaration and
replaces each body with one that only satisfies the compiler. The stubs are
compiled into a SWC that the mod uses as an external library; at runtime the
mod runs against the real classes in the game's SWF.

Relies on FFDec's output layout: a function signature on one line, its opening
brace alone on the next line at the same indent, and its closing brace alone
at that indent.

Usage: python3 -I make_stubs.py <decompiled scripts dir> <output dir>
"""
import os
import re
import sys

SIG = re.compile(r"^(\s*)(?:[\w$\s]+\s)?function\s+(?:(get|set)\s+)?([\w$]+)\s*\((.*)\)\s*(?::\s*([\w$.<>*]+))?\s*$")
OPEN = re.compile(r"^(\s*)\{\s*$")
DECL = re.compile(r"^\s*(?:[\w$]+\s+)*(?:class|interface)\s+[\w$]+|^\s*package\b")
BARE_REF = re.compile(r"^[\w$.]+;\s*$")
SUPER = re.compile(r"^\s*super\((.*)\);\s*$")
# Loose statements of a static initializer left in a class body (its loop
# header, an assignment), outside any function: dropped with the block.
STATEMENT = re.compile(r"^\s+(?:(?:while|for|if|do)\b|[\w$.]+(?:\[[^\]]*\])?\s*(?:[-+*/]?=[^=]|\+\+|--))")


def count_args(args):
    """Number of top-level comma-separated arguments in a call's argument text."""
    if not args.strip():
        return 0
    depth, n, quote = 0, 1, None
    i = 0
    while i < len(args):
        c = args[i]
        if quote:
            if c == "\\":
                i += 1
            elif c == quote:
                quote = None
        elif c in "\"'":
            quote = c
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        elif c == "," and depth == 0:
            n += 1
        i += 1
    return n


def stub_body(indent, name, kind, ret, cls, body):
    inner = indent + "   "
    if name == cls and kind is None and ret is None:
        # Constructor: keep the superclass call's arity so required base
        # constructor parameters are still satisfied.
        for line in body:
            m = SUPER.match(line)
            if m:
                n = count_args(m.group(1))
                if n:
                    return [indent + "{", inner + "var _u:*;", inner + "super(" + ",".join(["_u"] * n) + ");", indent + "}"]
        return [indent + "{", indent + "}"]
    if ret is None or ret == "void" or kind == "set":
        return [indent + "{", indent + "}"]
    return [indent + "{", inner + "var _u:*;", inner + "return _u;", indent + "}"]


def stub_file(text):
    lines = text.split("\n")
    out = []
    cls = None
    prev = ""  # last significant line already emitted
    i = 0
    while i < len(lines):
        line = lines[i]
        if line.lstrip().startswith("[Embed("):
            # Embed metadata can span lines; it ends at the line closing it.
            while i < len(lines) and not lines[i].rstrip().endswith(")]"):
                i += 1
            i += 1
            continue
        if cls and STATEMENT.match(line) and not re.search(r"\b(?:var|const|function)\b", line):
            i += 1
            continue
        if BARE_REF.match(line):
            # FFDec's trailing references that force an import; the stub
            # doesn't need them and they can name things that don't resolve.
            i += 1
            continue
        m = re.search(r"\b(?:class|interface)\s+([\w$]+)", line)
        if m and DECL.match(line):
            cls = m.group(1)
        o = OPEN.match(line)
        if o and not DECL.match(prev):
            indent = o.group(1)
            end = i + 1
            while end < len(lines) and lines[end] != indent + "}":
                end += 1
            body = lines[i + 1:end]
            s = SIG.match(prev)
            if s and s.group(1) == indent:
                out.extend(stub_body(indent, s.group(3), s.group(2), s.group(5), cls, body))
            # A brace block that doesn't follow a signature is a static
            # initializer: dropped.
            i = end + 1
            prev = out[-1] if out else ""
            continue
        out.append(line)
        if line.strip():
            prev = line
        i += 1
    return "\n".join(out)


# Flash-authored asset classes that redeclare their base class's fields; the
# real compiler accepted them, ours doesn't, and the mod never references them.
SKIP = {"assets/cart_picker.as"}


def main(src, dst):
    count = 0
    for root, _, files in os.walk(src):
        for f in files:
            if not f.endswith(".as"):
                continue
            p = os.path.join(root, f)
            if os.path.relpath(p, src).replace(os.sep, "/") in SKIP:
                continue
            q = os.path.join(dst, os.path.relpath(p, src))
            os.makedirs(os.path.dirname(q), exist_ok=True)
            with open(p, encoding="utf-8") as fh:
                text = fh.read()
            with open(q, "w", encoding="utf-8") as fh:
                fh.write(stub_file(text))
            count += 1
    print(f"stubbed {count} files into {dst}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
