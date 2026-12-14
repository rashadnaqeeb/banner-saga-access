"""Build, patch and deploy Banner Saga Access.

  python3 -I scripts/build.py setup      download FFDec, Royale and Prism into tools/
  python3 -I scripts/build.py stubs      decompile the game and build the stub SWC
  python3 -I scripts/build.py mod        check strings, compile src/ into build/BannerSagaAccess.swf
  python3 -I scripts/build.py install    mod + copy it and its string tables into the game
                                          (then Ctrl+Shift+R in game; no patch, no restart)
  python3 -I scripts/build.py speech     build the speech helpers: this platform's, and the
                                          Windows one wherever MinGW-w64 is installed
  python3 -I scripts/build.py patch      build the patched game SWF (boot hook)
  python3 -I scripts/build.py deploy     install + patch + speech helper into the game
  python3 -I scripts/build.py restore    put the game's original SWF back

The game directory is found automatically for Steam installs; set
BSA_GAME_DIR to the directory holding app.game-saga1.air.swf to override.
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
STUBS_SWC = os.path.join(DECOMP, "game-stubs.swc")

GAME_SWF = "app.game-saga1.air.swf"
BACKUP_SWF = GAME_SWF + ".bsa-original"
STAMP = "bsa-patched.sha256"
MOD_SWF = "BannerSagaAccess.swf"
WINDOWS = platform.system() == "Windows"
MAC = platform.system() == "Darwin"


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


def game_dir():
    env = os.environ.get("BSA_GAME_DIR")
    candidates = [env] if env else []
    if MAC:
        candidates.append(os.path.expanduser(
            "~/Library/Application Support/Steam/steamapps/common/tbs/The Banner Saga.app/Contents/Resources"))
    if WINDOWS:
        # Steam keeps one install folder name across platforms ("tbs" on the Mac); the
        # store name is a fallback. Every Steam library is searched, not just C:.
        for lib in steam_libraries():
            for name in ("tbs", "The Banner Saga"):
                candidates.append(os.path.join(lib, "steamapps", "common", name))
    for c in candidates:
        if c and os.path.exists(os.path.join(c, GAME_SWF)):
            return c
    sys.exit("Game not found; set BSA_GAME_DIR to the directory holding " + GAME_SWF)


def original_swf(gdir):
    """The game's unpatched SWF, backed up on first deploy.

    A Steam update replaces the patched SWF with a new original; that shows
    up as a game SWF matching neither the backup nor our last patch, and
    becomes the new backup.
    """
    current = os.path.join(gdir, GAME_SWF)
    backup = os.path.join(gdir, BACKUP_SWF)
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


def cmd_setup():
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


def cmd_stubs():
    gdir = game_dir()
    src = original_swf(gdir)
    scripts = os.path.join(DECOMP, "game-saga1")
    if os.path.exists(scripts):
        shutil.rmtree(scripts)
    run(["java", "-jar", FFDEC_JAR, "-export", "script", scripts, src])
    stubs = os.path.join(DECOMP, "stubs")
    if os.path.exists(stubs):
        shutil.rmtree(stubs)
    run([sys.executable, "-I", os.path.join(ROOT, "scripts", "make_stubs.py"), os.path.join(scripts, "scripts"), stubs])
    royale("compc", ["-source-path+=" + stubs, "-include-sources+=" + stubs, "-output", STUBS_SWC])


def cmd_mod():
    if not os.path.exists(STUBS_SWC):
        sys.exit("No stub SWC; run `build.py stubs` first")
    run([sys.executable, "-I", os.path.join(ROOT, "scripts", "check_loc.py")])
    src = os.path.join(ROOT, "src")
    royale("mxmlc", ["-external-library-path+=" + STUBS_SWC, "-source-path+=" + src,
                     "-output", os.path.join(BUILD, MOD_SWF), os.path.join(src, "BannerSagaAccess.as")])


def speech_dir(windows):
    return os.path.join(BUILD, "speech", "windows" if windows else "macos")


def mingw():
    """A MinGW-w64 compiler for 64-bit Windows: Homebrew's cross compiler, or gcc on Windows."""
    return shutil.which("x86_64-w64-mingw32-gcc") or (shutil.which("gcc") if WINDOWS else None)


def cmd_speech():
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
HOOK_IMPORT_AFTER = "import game.session.states.VideoState;"
HOOK_CLASS_OPEN = "public class GameMainDesktop extends GameApplicationDesktopAir\n   {\n"
HOOK_CALL_AFTER = "Platform.supportsOSFilePicker = true;"


def indent(block, prefix):
    return "\n".join(prefix + l if l.strip() else l for l in block.strip("\n").split("\n"))


def patched_main_class():
    decompiled = os.path.join(DECOMP, "game-saga1", "scripts", "GameMainDesktop.as")
    with open(decompiled, encoding="utf-8") as f:
        text = f.read()
    with open(os.path.join(ROOT, "hooks", "boot_members.as"), encoding="utf-8") as f:
        boot = f.read()
    imports = boot.split("// @imports", 1)[1].split("// @members", 1)[0]
    members = boot.split("// @members", 1)[1]
    for anchor in (HOOK_IMPORT_AFTER, HOOK_CLASS_OPEN, HOOK_CALL_AFTER):
        if anchor not in text:
            sys.exit("GameMainDesktop changed shape; update the boot hook in build.py (missing: " + anchor.strip() + ")")
    text = text.replace(HOOK_IMPORT_AFTER, HOOK_IMPORT_AFTER + "\n" + indent(imports, "   "), 1)
    text = text.replace(HOOK_CLASS_OPEN, HOOK_CLASS_OPEN + "\n" + indent(members, "      ") + "\n", 1)
    text = text.replace(HOOK_CALL_AFTER, HOOK_CALL_AFTER + "\n         bsaBoot(this);", 1)
    return text


def cmd_patch():
    gdir = game_dir()
    src = original_swf(gdir)
    work = os.path.join(BUILD, "patch")
    os.makedirs(work, exist_ok=True)
    main_as = os.path.join(work, "GameMainDesktop.as")
    with open(main_as, "w", encoding="utf-8") as f:
        f.write(patched_main_class())
    out = os.path.join(BUILD, GAME_SWF)
    run(["java", "-jar", FFDEC_JAR, "-replace", src, out, "GameMainDesktop", main_as])


def cmd_install():
    """The mod SWF and its string tables, into <appdir>/bsa/."""
    cmd_mod()
    dest = os.path.join(game_dir(), "bsa")
    os.makedirs(dest, exist_ok=True)
    shutil.copy2(os.path.join(BUILD, MOD_SWF), dest)
    locale = os.path.join(dest, "locale")
    if os.path.exists(locale):
        shutil.rmtree(locale)
    shutil.copytree(os.path.join(ROOT, "assets", "locale"), locale)
    print("installed the mod into", dest)


def cmd_deploy():
    cmd_install()
    cmd_patch()
    gdir = game_dir()
    patched = os.path.join(BUILD, GAME_SWF)
    shutil.copy2(patched, os.path.join(gdir, GAME_SWF))
    with open(os.path.join(gdir, STAMP), "w") as f:
        f.write(sha256(patched) + "\n")
    dest = os.path.join(gdir, "bsa")
    speech = speech_dir(WINDOWS)
    if os.path.exists(speech):
        for f in os.listdir(speech):
            shutil.copy2(os.path.join(speech, f), dest)
    else:
        print("no speech helper built for this platform; run build.py speech")
    print("deployed to", gdir)


def cmd_restore():
    gdir = game_dir()
    backup = os.path.join(gdir, BACKUP_SWF)
    if not os.path.exists(backup):
        sys.exit("No backup; the game SWF was never patched")
    shutil.copy2(backup, os.path.join(gdir, GAME_SWF))
    for p in (os.path.join(gdir, STAMP),):
        if os.path.exists(p):
            os.remove(p)
    print("restored the original game SWF")


COMMANDS = {"setup": cmd_setup, "stubs": cmd_stubs, "mod": cmd_mod, "install": cmd_install, "speech": cmd_speech,
            "patch": cmd_patch, "deploy": cmd_deploy, "restore": cmd_restore}

if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in COMMANDS:
        sys.exit(__doc__)
    COMMANDS[sys.argv[1]]()
