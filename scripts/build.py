"""Build and deploy Banner Saga Access, for any of the three games.

  python3 -I scripts/build.py setup               download FFDec, Royale and Prism into tools/
  python3 -I scripts/build.py stubs [games]       decompile the games and build their stub SWCs
  python3 -I scripts/build.py mod [games]         check strings, compile src/ for each game
  python3 -I scripts/build.py install [games]     mod + copy it and its string tables into the games
                                                   (then Ctrl+Shift+R in game; no restart)
  python3 -I scripts/build.py speech              build the speech helpers: this platform's, and the
                                                   Windows one wherever MinGW-w64 is installed
  python3 -I scripts/build.py sign              sign the macOS speech helper with a Developer ID and have
                                                   Apple notarize it (BSA_SIGN_IDENTITY, default the
                                                   keychain's Developer ID Application; BSA_NOTARY_PROFILE,
                                                   a notarytool keychain profile, default notary)
  python3 -I scripts/build.py boot                build the boot loader (bsa/boot.swf, all games)
  python3 -I scripts/build.py deploy [games]      install + boot loader + speech helper into the games,
                                                   and point their descriptors at the boot loader
  python3 -I scripts/build.py restore [games]     point the games' descriptors back at their own SWFs
  python3 -I scripts/build.py dist                the release of the version in VERSION:
                                                   build/dist/BannerSagaAccess-X.Y.Z.zip for all three games and both platforms, and its
                                                   loadstone-release.json (needs all three games and
                                                   both speech helpers, the macOS one signed, and
                                                   Loadstone beside this repo)

Games are 1, 2 and 3 (The Banner Saga 1 to 3); without any, every game
that is installed (for mod: every game with stubs). The game directories
are found automatically for Steam installs (on Windows the SWF is in the
install's win32 folder); set BSA_GAME_DIR_1 (2, 3) to the directory holding
app.game-saga1.air.swf (saga2, saga3) to override.

The same source is compiled once per game, against that game's own stubs,
with CONFIG::SAGA set to its number (and CONFIG::saga1 ... CONFIG::saga3
for conditional blocks) and CONFIG::VERSION to the VERSION file, so each game's build is checked against its API.
"""
import re
import os
import platform
import shutil
import subprocess
import sys
import urllib.request
import struct
import zipfile
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, "tools")
BUILD = os.path.join(ROOT, "build")
# Decompiled game code is reference material, gitignored; never commit it.
DECOMP = os.path.join(ROOT, "tbs-decompiled")

FFDEC_VERSION = "26.4.0"
ROYALE_VERSION = "0.9.12"
PRISM_VERSION = "v0.18.3"

FFDEC_JAR = os.path.join(TOOLS, "ffdec", "ffdec-cli.jar")
AIRGLOBAL = os.path.join(TOOLS, "ffdec", "flashlib", "airglobal.swc")
ROYALE = os.path.join(TOOLS, "royale", f"apache-royale-{ROYALE_VERSION}-bin-js-swf", "royale-asjs")

MOD_SWF = "BannerSagaAccess.swf"
BOOT_SWF = "boot.swf"
# The application descriptor: <content> names the SWF the game starts from.
DESCRIPTOR = os.path.join("META-INF", "AIR", "application.xml")
WINDOWS = platform.system() == "Windows"
MAC = platform.system() == "Darwin"

# Steam keeps one install folder name across platforms (tbs, tbs2, tbs3); the
# store name is a fallback on Windows.
GAMES = {
    1: {"folder": "tbs", "app": "The Banner Saga.app", "name": "The Banner Saga"},
    2: {"folder": "tbs2", "app": "The Banner Saga 2.app", "name": "The Banner Saga 2"},
    3: {"folder": "tbs3", "app": "The Banner Saga 3.app", "name": "The Banner Saga 3"},
}


def game_swf(n):
    return f"app.game-saga{n}.air.swf"


def scripts_dir(n):
    return os.path.join(DECOMP, f"game-saga{n}")


def stubs_dir(n):
    return os.path.join(DECOMP, f"stubs{n}")


def stubs_swc(n):
    return os.path.join(DECOMP, f"game-stubs{n}.swc")


def build_dir(n):
    return os.path.join(BUILD, f"saga{n}")


def mod_version():
    """The mod's version, from VERSION: compiled into the mod, which compares it
    with the latest release's tag, and the name of the release."""
    with open(os.path.join(ROOT, "VERSION"), encoding="utf-8") as f:
        version = f.read().strip()
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        sys.exit("VERSION must hold X.Y.Z")
    return version


def run(cmd, **kw):
    print("+", " ".join(cmd))
    subprocess.run(cmd, check=True, **kw)


def steam_libraries():
    """Windows Steam library folders: the default installs, plus those libraryfolders.vdf lists."""
    libs = []
    for base in (r"C:\Program Files (x86)\Steam", r"C:\Program Files\Steam"):
        libs.append(base)
        vdf = os.path.join(base, "steamapps", "libraryfolders.vdf")
        if os.path.exists(vdf):
            with open(vdf, encoding="utf-8", errors="replace") as f:
                for m in re.finditer(r'"path"\s+"([^"]+)"', f.read()):
                    libs.append(m.group(1).replace("\\\\", "\\"))
    return list(dict.fromkeys(libs))


def find_game_dir(n):
    """The directory holding game n's SWF, or None when it isn't installed."""
    g = GAMES[n]
    env = os.environ.get(f"BSA_GAME_DIR_{n}")
    candidates = [env] if env else []
    if MAC:
        candidates.append(os.path.expanduser(
            f"~/Library/Application Support/Steam/steamapps/common/{g['folder']}/{g['app']}/Contents/Resources"))
    if WINDOWS:
        # Windows installs keep the application directory in win32/ (game 1,
        # checked); the folder itself is a fallback.
        for lib in steam_libraries():
            for name in (g["folder"], g["name"]):
                folder = os.path.join(lib, "steamapps", "common", name)
                candidates += [os.path.join(folder, "win32"), folder]
    for c in candidates:
        if c and os.path.exists(os.path.join(c, game_swf(n))):
            return c
    return None


def game_dir(n):
    d = find_game_dir(n)
    if not d:
        sys.exit(f"{GAMES[n]['name']} not found; set BSA_GAME_DIR_{n} to the directory holding {game_swf(n)}")
    return d


def download(url, dest):
    print("download", url)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    urllib.request.urlretrieve(url, dest)


def cmd_setup(games):
    ffdec_dir = os.path.join(TOOLS, "ffdec")
    if not os.path.exists(FFDEC_JAR):
        z = os.path.join(TOOLS, "dl", f"ffdec_{FFDEC_VERSION}.zip")
        download(f"https://github.com/jindrapetrik/jpexs-decompiler/releases/download/version{FFDEC_VERSION}/ffdec_{FFDEC_VERSION}.zip", z)
        zipfile.ZipFile(z).extractall(ffdec_dir)
    if not os.path.exists(ROYALE):
        print("Royale: run `npm pack @apache-royale/royale-js-swf@" + ROYALE_VERSION + "` in tools/royale and extract it")
    prism = os.path.join(TOOLS, "prism")
    for name in ("prism-macos-universal", "prism-windows-x64"):
        if not os.path.exists(os.path.join(prism, name)):
            z = os.path.join(prism, "dl", name + ".zip")
            download(f"https://github.com/ethindp/prism/releases/download/{PRISM_VERSION}/{name}.zip", z)
            zipfile.ZipFile(z).extractall(os.path.join(prism, name))


def royale(tool, args):
    empty = os.path.join(BUILD, "empty-config.xml")
    os.makedirs(BUILD, exist_ok=True)
    if not os.path.exists(empty):
        with open(empty, "w") as f:
            f.write("<royale-config></royale-config>\n")
    run(["java", "-jar", os.path.join(ROYALE, "lib", tool + ".jar"), "-load-config=" + empty,
         "-external-library-path+=" + AIRGLOBAL, "-swf-version=36"] + args)


def cmd_stubs(games):
    for n in games:
        src = os.path.join(game_dir(n), game_swf(n))
        scripts = scripts_dir(n)
        if os.path.exists(scripts):
            shutil.rmtree(scripts)
        run(["java", "-jar", FFDEC_JAR, "-export", "script", scripts, src])
        stubs = stubs_dir(n)
        if os.path.exists(stubs):
            shutil.rmtree(stubs)
        run([sys.executable, "-I", os.path.join(ROOT, "scripts", "make_stubs.py"), os.path.join(scripts, "scripts"), stubs])
        royale("compc", ["-source-path+=" + stubs, "-include-sources+=" + stubs, "-output", stubs_swc(n)])


def cmd_mod(games):
    run([sys.executable, "-I", os.path.join(ROOT, "scripts", "check_loc.py")])
    src = os.path.join(ROOT, "src")
    version = mod_version()
    for n in games:
        if not os.path.exists(stubs_swc(n)):
            sys.exit(f"No stub SWC for game {n}; run `build.py stubs {n}` first")
        defines = ["-define=CONFIG::SAGA," + str(n), f'-define=CONFIG::VERSION,"{version}"'] + [f"-define=CONFIG::saga{i},{'true' if i == n else 'false'}" for i in GAMES]
        royale("mxmlc", defines + ["-external-library-path+=" + stubs_swc(n), "-source-path+=" + src,
                                   "-output", os.path.join(build_dir(n), MOD_SWF), os.path.join(src, "BannerSagaAccess.as")])


def speech_dir(windows):
    return os.path.join(BUILD, "speech", "windows" if windows else "macos")


def mingw():
    """A MinGW-w64 compiler for 64-bit Windows: Homebrew's cross compiler, or gcc on Windows."""
    return shutil.which("x86_64-w64-mingw32-gcc") or (shutil.which("gcc") if WINDOWS else None)


def cmd_speech(games):
    built = False
    if MAC:
        out = speech_dir(False)
        os.makedirs(out, exist_ok=True)
        pr = os.path.join(TOOLS, "prism", "prism-macos-universal")
        run(["clang", "-O2", "-Wall", "-arch", "arm64", "-arch", "x86_64", "-mmacosx-version-min=11.0",
             "-I" + os.path.join(pr, "include"), os.path.join(ROOT, "speech", "bsa_speech.c"),
             "-L" + os.path.join(pr, "dynamic", "release", "lib"), "-lprism",
             "-Wl,-rpath,@executable_path", "-o", os.path.join(out, "bsa_speech")])
        shutil.copy2(os.path.join(pr, "dynamic", "release", "lib", "libprism.dylib"), out)
        built = True
    gcc = mingw()
    if gcc:
        # Linked straight against prism.dll, which sits next to the helper; Prism's
        # other DLLs are shims for programs written against Tolk and the like.
        out = speech_dir(True)
        os.makedirs(out, exist_ok=True)
        pr = os.path.join(TOOLS, "prism", "prism-windows-x64")
        dll = os.path.join(pr, "dynamic", "release", "bin", "prism.dll")
        run([gcc, "-O2", "-Wall", "-I" + os.path.join(pr, "include"), os.path.join(ROOT, "speech", "bsa_speech.c"),
             dll, "-static-libgcc", "-o", os.path.join(out, "bsa_speech.exe")])
        shutil.copy2(dll, out)
        built = True
    elif WINDOWS:
        sys.exit("The Windows speech helper needs MinGW-w64 (gcc), or build it on the Mac with Homebrew's mingw-w64")
    if not built:
        sys.exit("Speech helper build for this platform isn't set up yet")


def mac_helper_files():
    out = speech_dir(False)
    return [os.path.join(out, "bsa_speech"), os.path.join(out, "libprism.dylib")]


def cmd_sign(games):
    """Sign the macOS helper with the hardened runtime and a secure timestamp,
    then have Apple notarize it, so it runs after a download whether or not
    the quarantine flag was cleared. A bare executable or dylib can't be
    stapled; Gatekeeper checks the ticket online the first time."""
    if not MAC:
        sys.exit("Signing the macOS speech helper needs a Mac")
    files = mac_helper_files()
    if not all(os.path.exists(f) for f in files):
        sys.exit("No macOS speech helper; run build.py speech")
    identity = os.environ.get("BSA_SIGN_IDENTITY", "Developer ID Application")
    profile = os.environ.get("BSA_NOTARY_PROFILE", "notary")
    exe, dylib = files
    run(["codesign", "--force", "--options", "runtime", "--timestamp", "-s", identity, dylib])
    run(["codesign", "--force", "--options", "runtime", "--timestamp", "-s", identity,
         "--entitlements", os.path.join(ROOT, "speech", "entitlements.plist"), exe])
    archive = os.path.join(BUILD, "speech", "notarize.zip")
    if os.path.exists(archive):
        os.remove(archive)
    run(["ditto", "-c", "-k", "--keepParent", speech_dir(False), archive])
    print("+ xcrun notarytool submit (waits for Apple)")
    result = subprocess.run(["xcrun", "notarytool", "submit", archive, "--keychain-profile", profile, "--wait"],
                            capture_output=True, text=True)
    os.remove(archive)
    print(result.stdout + result.stderr)
    # notarytool exits 0 for a rejected submission too; only Accepted counts.
    if result.returncode != 0 or "status: Accepted" not in result.stdout:
        sys.exit(f"Notarization failed; see xcrun notarytool log <id> --keychain-profile {profile}")
    for f in files:
        run(["codesign", "--verify", "--strict", f])


def mac_helper_signed():
    """True when both macOS helper files carry a Developer ID signature with
    the hardened runtime, as build.py sign leaves them."""
    for f in mac_helper_files():
        info = subprocess.run(["codesign", "-dvv", f], capture_output=True, text=True).stderr
        if "Authority=Developer ID Application" not in info or "(runtime)" not in info:
            return False
    return True


def boot_swf():
    return os.path.join(BUILD, BOOT_SWF)


def cmd_boot(games=None):
    """boot/BsaBoot.as compiled, plus a second frame placing a symbol bound to
    the game's main class, so the class is constructed by the timeline, with
    the stage it needs (see BsaBoot). One SWF serves all three games."""
    raw = os.path.join(BUILD, "boot-frame1.swf")
    royale("mxmlc", ["-compress=false", "-default-size", "1024", "768", "-default-frame-rate", "100",
                     "-default-background-color", "0x000000", "-output", raw,
                     os.path.join(ROOT, "boot", "BsaBoot.as")])
    with open(raw, "rb") as f:
        data = f.read()
    if data[:3] != b"FWS":
        sys.exit("boot: expected an uncompressed SWF from mxmlc")
    body = data[8:]
    header = (5 + 4 * (body[0] >> 3) + 7) // 8 + 4
    pos, tags = header, []
    while pos < len(body):
        code_length = struct.unpack_from("<H", body, pos)[0]
        code, length = code_length >> 6, code_length & 0x3f
        start = pos + 2
        if length == 0x3f:
            length = struct.unpack_from("<I", body, start)[0]
            start += 4
        tags.append((code, body[start:start + length]))
        pos = start + length
    if [c for c, _ in tags[-2:]] != [1, 0]:
        sys.exit("boot: expected the SWF to end with ShowFrame and End")

    def tag(code, payload=b""):
        return struct.pack("<HI", code << 6 | 0x3f, len(payload)) + payload

    out = b"".join(tag(c, p) for c, p in tags[:-1])
    # DefineSprite 1: one empty frame. SymbolClass binds it to the main class;
    # PlaceObject2 puts it at depth 1. Then ShowFrame and End.
    out += tag(39, struct.pack("<HH", 1, 1) + tag(1) + tag(0))
    out += tag(76, struct.pack("<HH", 1, 1) + b"GameMainDesktop\0")
    out += tag(26, bytes([0x02]) + struct.pack("<HH", 1, 1))
    out += tag(1) + tag(0)
    body = body[:header - 2] + struct.pack("<H", 2) + out
    with open(boot_swf(), "wb") as f:
        f.write(b"CWS" + data[3:4] + struct.pack("<I", len(body) + 8) + zlib.compress(body, 9))
    os.remove(raw)
    print("built", boot_swf())


def descriptor_content(n, gdir, to_boot):
    """Points game n's descriptor at the boot loader (or back at the game's
    own SWF). Only the <content> element changes."""
    path = os.path.join(gdir, DESCRIPTOR)
    with open(path, encoding="utf-8", newline="") as f:
        text = f.read()
    boot = "<content>bsa/" + BOOT_SWF + "</content>"
    game = "<content>" + game_swf(n) + "</content>"
    old, new = (game, boot) if to_boot else (boot, game)
    if new in text:
        return
    if old not in text:
        sys.exit(f"{GAMES[n]['name']}: {DESCRIPTOR} names neither {game_swf(n)} nor the boot loader")
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text.replace(old, new, 1))


def cmd_install(games):
    """The mod SWF and its string tables, into <appdir>/bsa/."""
    cmd_mod(games)
    for n in games:
        dest = os.path.join(game_dir(n), "bsa")
        os.makedirs(dest, exist_ok=True)
        shutil.copy2(os.path.join(build_dir(n), MOD_SWF), dest)
        locale = os.path.join(dest, "locale")
        if os.path.exists(locale):
            shutil.rmtree(locale)
        shutil.copytree(os.path.join(ROOT, "assets", "locale"), locale)
        print("installed the mod into", dest)


def cmd_deploy(games):
    cmd_install(games)
    cmd_boot()
    speech = speech_dir(WINDOWS)
    for n in games:
        gdir = game_dir(n)
        dest = os.path.join(gdir, "bsa")
        shutil.copy2(boot_swf(), dest)
        descriptor_content(n, gdir, True)
        if os.path.exists(speech):
            for f in os.listdir(speech):
                shutil.copy2(os.path.join(speech, f), dest)
        else:
            print("no speech helper built for this platform; run build.py speech")
        print("deployed to", gdir)


def cmd_restore(games):
    """The game starts from its own SWF again; the mod's files stay in bsa/."""
    for n in games:
        gdir = game_dir(n)
        descriptor_content(n, gdir, False)
        print(GAMES[n]["name"], "starts without the mod")


def cmd_dist():
    """One release for all three games: Loadstone installs it into each copy
    (loadstone-packages/banner-saga-access.json routes saga<n>/ by which game
    the folder holds). Layout: saga<n>/bsa/ holds what goes into that game's
    bsa/ (the boot loader, the mod and its strings), speech/<platform>/ the
    helper that goes there too."""
    version = mod_version()
    games = sorted(GAMES)
    cmd_mod(games)
    cmd_boot()
    for windows in (False, True):
        if not os.path.isdir(speech_dir(windows)):
            sys.exit("No " + ("Windows" if windows else "macOS") + " speech helper; run build.py speech")
    if MAC and not mac_helper_signed():
        sys.exit("The macOS speech helper isn't signed and notarized; run build.py sign")
    dist = os.path.join(BUILD, "dist")
    stage = os.path.join(dist, "stage")
    if os.path.exists(stage):
        shutil.rmtree(stage)
    for n in games:
        bsa = os.path.join(stage, f"saga{n}", "bsa")
        os.makedirs(bsa)
        shutil.copy2(boot_swf(), bsa)
        shutil.copy2(os.path.join(build_dir(n), MOD_SWF), bsa)
        shutil.copytree(os.path.join(ROOT, "assets", "locale"), os.path.join(bsa, "locale"))
    for windows in (False, True):
        shutil.copytree(speech_dir(windows), os.path.join(stage, "speech", "windows" if windows else "macos"))
    # The mod's license and Prism's (MPL-2.0, with the notices of the code in
    # it), which ships in both helpers. Loadstone doesn't install these.
    shutil.copy2(os.path.join(ROOT, "LICENSE"), stage)
    shutil.copytree(os.path.join(TOOLS, "prism", "prism-macos-universal", "LICENSES"),
                    os.path.join(stage, "licenses", "prism"))
    shutil.copy2(os.path.join(TOOLS, "prism", "prism-macos-universal", "NOTICE"),
                 os.path.join(stage, "licenses", "prism"))
    name = f"BannerSagaAccess-{version}"
    archive = shutil.make_archive(os.path.join(dist, name), "zip", stage)
    shutil.rmtree(stage)
    print("wrote", archive)
    loadstone = os.environ.get("LOADSTONE_DIR", os.path.join(os.path.dirname(ROOT), "loadstone"))
    if not os.path.exists(os.path.join(loadstone, "Cargo.toml")):
        sys.exit("Loadstone checkout not found beside this repo (or LOADSTONE_DIR); loadstone-release.json not written")
    run(["cargo", "run", "-q", "-p", "loadstone-cli", "--manifest-path", os.path.join(loadstone, "Cargo.toml"), "--",
         "package", "--version", version, "--manifest", os.path.join(ROOT, "loadstone-packages", "banner-saga-access.json"),
         "--artifact", archive, "--out", os.path.join(dist, "loadstone-release.json")])


COMMANDS = {"setup": cmd_setup, "stubs": cmd_stubs, "mod": cmd_mod, "install": cmd_install, "speech": cmd_speech, "sign": cmd_sign,
            "deploy": cmd_deploy, "restore": cmd_restore}

if __name__ == "__main__":
    if sys.argv[1:] == ["dist"]:
        cmd_dist()
        sys.exit()
    if sys.argv[1:] == ["boot"]:
        cmd_boot()
        sys.exit()
    if len(sys.argv) < 2 or sys.argv[1] not in COMMANDS or any(a not in ("1", "2", "3") for a in sys.argv[2:]):
        sys.exit(__doc__)
    chosen = sorted({int(a) for a in sys.argv[2:]})
    if not chosen:
        if sys.argv[1] == "mod":
            chosen = [n for n in GAMES if os.path.exists(stubs_swc(n))]
        else:
            chosen = [n for n in GAMES if find_game_dir(n)]
    COMMANDS[sys.argv[1]](chosen)
