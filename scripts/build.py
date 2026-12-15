"""Build, patch and deploy Banner Saga Access, for any of the three games.

  python3 -I scripts/build.py setup               download FFDec, Royale and Prism into tools/
  python3 -I scripts/build.py stubs [games]       decompile the games and build their stub SWCs
  python3 -I scripts/build.py mod [games]         check strings, compile src/ for each game
  python3 -I scripts/build.py install [games]     mod + copy it and its string tables into the games
                                                   (then Ctrl+Shift+R in game; no patch, no restart)
  python3 -I scripts/build.py speech              build the speech helpers: this platform's, and the
                                                   Windows one wherever MinGW-w64 is installed
  python3 -I scripts/build.py patch [games]       build the patched game SWFs (boot hook)
  python3 -I scripts/build.py deploy [games]      install + patch + speech helper into the games
  python3 -I scripts/build.py restore [games]     put the games' original SWFs back
  python3 -I scripts/build.py dist VERSION        the release: build/dist/BannerSagaAccess-VERSION.zip
                                                   for all three games and both platforms, and its
                                                   loadstone-release.json (needs all three games and
                                                   both speech helpers, and Loadstone beside this repo)

Games are 1, 2 and 3 (The Banner Saga 1 to 3); without any, every game
that is installed (for mod: every game with stubs). The game directories
are found automatically for Steam installs; set BSA_GAME_DIR_1 (2, 3) to
the directory holding app.game-saga1.air.swf (saga2, saga3) to override.

The same source is compiled once per game, against that game's own stubs,
with CONFIG::SAGA set to its number (and CONFIG::saga1 ... CONFIG::saga3
for conditional blocks), so each game's build is checked against its API.
"""
import hashlib
import re
import os
import platform
import shutil
import subprocess
import sys
import urllib.request
import zipfile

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
STAMP = "bsa-patched.sha256"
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


def backup_swf(n):
    return game_swf(n) + ".bsa-original"


def scripts_dir(n):
    return os.path.join(DECOMP, f"game-saga{n}")


def stubs_dir(n):
    return os.path.join(DECOMP, f"stubs{n}")


def stubs_swc(n):
    return os.path.join(DECOMP, f"game-stubs{n}.swc")


def build_dir(n):
    return os.path.join(BUILD, f"saga{n}")


def run(cmd, **kw):
    print("+", " ".join(cmd))
    subprocess.run(cmd, check=True, **kw)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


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
        for lib in steam_libraries():
            for name in (g["folder"], g["name"]):
                candidates.append(os.path.join(lib, "steamapps", "common", name))
    for c in candidates:
        if c and os.path.exists(os.path.join(c, game_swf(n))):
            return c
    return None


def game_dir(n):
    d = find_game_dir(n)
    if not d:
        sys.exit(f"{GAMES[n]['name']} not found; set BSA_GAME_DIR_{n} to the directory holding {game_swf(n)}")
    return d


def original_swf(n, gdir):
    """The game's unpatched SWF, backed up on first deploy.

    A Steam update replaces the patched SWF with a new original; that shows
    up as a game SWF matching neither the backup nor our last patch, and
    becomes the new backup.
    """
    current = os.path.join(gdir, game_swf(n))
    backup = os.path.join(gdir, backup_swf(n))
    stamp = os.path.join(gdir, STAMP)
    patched_hash = open(stamp).read().strip() if os.path.exists(stamp) else None
    if not os.path.exists(backup):
        shutil.copy2(current, backup)
    else:
        h = sha256(current)
        if h != patched_hash and h != sha256(backup):
            print("Game SWF changed (update?); taking it as the new original")
            shutil.copy2(current, backup)
    return backup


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
        src = original_swf(n, game_dir(n))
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
    for n in games:
        if not os.path.exists(stubs_swc(n)):
            sys.exit(f"No stub SWC for game {n}; run `build.py stubs {n}` first")
        defines = ["-define=CONFIG::SAGA," + str(n)] + [f"-define=CONFIG::saga{i},{'true' if i == n else 'false'}" for i in GAMES]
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


# The boot hook: the boot loader's members (hooks/boot_members.as) are merged
# into GameMainDesktop, whose constructor then ends by calling bsaBoot.
HOOK_IMPORT_AFTER = "package\n{\n"
HOOK_CLASS_OPEN = "public class GameMainDesktop extends GameApplicationDesktopAir\n   {\n"
HOOK_CALL_AFTER = "Platform.supportsOSFilePicker = true;"


def indent(block, prefix):
    return "\n".join(prefix + l if l.strip() else l for l in block.strip("\n").split("\n"))


def patched_main_class(n):
    decompiled = os.path.join(scripts_dir(n), "scripts", "GameMainDesktop.as")
    with open(decompiled, encoding="utf-8") as f:
        text = f.read().replace("\r\n", "\n")
    with open(os.path.join(ROOT, "hooks", "boot_members.as"), encoding="utf-8") as f:
        boot = f.read()
    imports = boot.split("// @imports", 1)[1].split("// @members", 1)[0]
    members = boot.split("// @members", 1)[1]
    for anchor in (HOOK_IMPORT_AFTER, HOOK_CLASS_OPEN, HOOK_CALL_AFTER):
        if anchor not in text:
            sys.exit("GameMainDesktop changed shape; update the boot hook in build.py (missing: " + anchor.strip() + ")")
    text = text.replace(HOOK_IMPORT_AFTER, HOOK_IMPORT_AFTER + indent(imports, "   ") + "\n", 1)
    text = text.replace(HOOK_CLASS_OPEN, HOOK_CLASS_OPEN + "\n" + indent(members, "      ") + "\n", 1)
    text = text.replace(HOOK_CALL_AFTER, HOOK_CALL_AFTER + "\n         bsaBoot(this);", 1)
    return text


def cmd_patch(games):
    for n in games:
        src = original_swf(n, game_dir(n))
        work = os.path.join(build_dir(n), "patch")
        os.makedirs(work, exist_ok=True)
        main_as = os.path.join(work, "GameMainDesktop.as")
        with open(main_as, "w", encoding="utf-8") as f:
            f.write(patched_main_class(n))
        out = os.path.join(build_dir(n), game_swf(n))
        run(["java", "-jar", FFDEC_JAR, "-replace", src, out, "GameMainDesktop", main_as])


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
    cmd_patch(games)
    speech = speech_dir(WINDOWS)
    for n in games:
        gdir = game_dir(n)
        patched = os.path.join(build_dir(n), game_swf(n))
        shutil.copy2(patched, os.path.join(gdir, game_swf(n)))
        with open(os.path.join(gdir, STAMP), "w") as f:
            f.write(sha256(patched) + "\n")
        dest = os.path.join(gdir, "bsa")
        if os.path.exists(speech):
            for f in os.listdir(speech):
                shutil.copy2(os.path.join(speech, f), dest)
        else:
            print("no speech helper built for this platform; run build.py speech")
        print("deployed to", gdir)


def cmd_restore(games):
    for n in games:
        gdir = game_dir(n)
        backup = os.path.join(gdir, backup_swf(n))
        if not os.path.exists(backup):
            print(f"{GAMES[n]['name']}: no backup; the game SWF was never patched")
            continue
        shutil.copy2(backup, os.path.join(gdir, game_swf(n)))
        stamp = os.path.join(gdir, STAMP)
        if os.path.exists(stamp):
            os.remove(stamp)
        print("restored the original SWF of", GAMES[n]["name"])


def cmd_dist(version):
    """One release for all three games: Loadstone installs it into each copy
    (loadstone-packages/banner-saga-access.json routes saga<n>/ by which game
    the folder holds). Layout: saga<n>/ holds what goes into that game's
    directory (its patched SWF and bsa/), speech/<platform>/ the helper that
    goes into bsa/."""
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        sys.exit("VERSION must be X.Y.Z")
    games = sorted(GAMES)
    cmd_mod(games)
    cmd_patch(games)
    for windows in (False, True):
        if not os.path.isdir(speech_dir(windows)):
            sys.exit("No " + ("Windows" if windows else "macOS") + " speech helper; run build.py speech")
    dist = os.path.join(BUILD, "dist")
    stage = os.path.join(dist, "stage")
    if os.path.exists(stage):
        shutil.rmtree(stage)
    for n in games:
        bsa = os.path.join(stage, f"saga{n}", "bsa")
        os.makedirs(bsa)
        shutil.copy2(os.path.join(build_dir(n), game_swf(n)), os.path.join(stage, f"saga{n}"))
        shutil.copy2(os.path.join(build_dir(n), MOD_SWF), bsa)
        shutil.copytree(os.path.join(ROOT, "assets", "locale"), os.path.join(bsa, "locale"))
    for windows in (False, True):
        shutil.copytree(speech_dir(windows), os.path.join(stage, "speech", "windows" if windows else "macos"))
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


COMMANDS = {"setup": cmd_setup, "stubs": cmd_stubs, "mod": cmd_mod, "install": cmd_install, "speech": cmd_speech,
            "patch": cmd_patch, "deploy": cmd_deploy, "restore": cmd_restore}

if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "dist":
        cmd_dist(sys.argv[2].lstrip("v"))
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
