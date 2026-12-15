"""Send development commands to the running mod, then print the new log lines.

  python3 -I scripts/devcmd.py next next press "wait 1500" dump

  python3 -I scripts/devcmd.py launch [game] [args]   start a game muted, in a window
  python3 -I scripts/devcmd.py quit      close it and put the player's settings back

Games are 1, 2 and 3 (launch's default is 1). Every other command goes to
the game a launch started, else to the first game.

Commands: next, prev, tab, shifttab, home, end, left, right, press, escape,
space, delete, where, dump, tree, reload, "key <flash.ui.Keyboard name>" (a real key event
inside the game, e.g. "key escape"), "wait <ms>". The mod polls
bsa_cmd.txt in the game's application storage directory (see
src/bsa/dev/DevCommands.as), so nothing is sent to the desktop's keyboard.
"""
import os
import platform
import subprocess
import sys
import shutil
import time

# build.py finds the Windows install (-I leaves this folder off the path).
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build

WINDOWS = platform.system() == "Windows"

GAMES = {
    1: {"name": "The Banner Saga", "folder": "tbs", "store": "TheBannerSaga", "appid": "237990"},
    2: {"name": "The Banner Saga 2", "folder": "tbs2", "store": "TheBannerSaga2", "appid": "281640"},
    3: {"name": "The Banner Saga 3", "folder": "tbs3", "store": "TheBannerSaga3", "appid": "485460"},
}


def store(n):
    if WINDOWS:
        return os.path.join(os.environ["APPDATA"], GAMES[n]["store"], "Local Store")
    return os.path.expanduser(f"~/Library/Application Support/{GAMES[n]['store']}/Local Store")


# Written by launch, so quit never closes a game the player started.
def test_run(n):
    return os.path.join(store(n), "bsa_test_run")


def pick(n=None):
    """Sets the paths for game n, else for the game a launch started, else game 1."""
    global GAME_N, STORE, CMD, LOG, MUTE, SETTINGS, KEPT, NO_SETTINGS, GAME, EXE, TEST_RUN, APP
    if n is None:
        n = next((g for g in GAMES if os.path.exists(test_run(g))), 1)
    GAME_N = n
    STORE = store(n)
    CMD = os.path.join(STORE, "bsa_cmd.txt")
    LOG = os.path.join(STORE, "bsa.log")
    MUTE = os.path.join(STORE, "bsa_mute")
    # The game saves its options with the launch's sound=false and window size in
    # them; launch keeps the player's copy here and quit puts it back.
    SETTINGS = os.path.join(STORE, "settings_global_0.json")
    KEPT = os.path.join(STORE, "bsa_settings_kept.json")
    # The player had no options yet: quit removes the launch's.
    NO_SETTINGS = os.path.join(STORE, "bsa_settings_none")
    GAME = GAMES[n]["name"] + ".mach0"
    EXE = GAMES[n]["name"] + ".exe"
    TEST_RUN = test_run(n)
    APP = os.path.expanduser(f"~/Library/Application Support/Steam/steamapps/common/{GAMES[n]['folder']}/{GAMES[n]['name']}.app")


def launch(args):
    """Starts the game in a window, sound and videos off, with the mod's speech muted.

    Refuses while the game is running, which would be the player's. The
    player's options are kept aside for quit to restore.

    Runs the game's launcher directly, as Steam asks before passing arguments
    on. SteamAppId keeps the game from restarting itself through Steam, which
    must be running.
    """
    if WINDOWS:
        gdir = build.find_game_dir(GAME_N)
        if not gdir:
            sys.exit(f"{GAMES[GAME_N]['name']} not found; set BSA_GAME_DIR_{GAME_N}")
        cmd, kw = [os.path.join(gdir, EXE)], {
            "cwd": gdir, "creationflags": subprocess.DETACHED_PROCESS | subprocess.CREATE_NEW_PROCESS_GROUP}
    elif platform.system() == "Darwin":
        cmd, kw = [os.path.join(APP, "Contents", "MacOS", GAMES[GAME_N]["name"])], {"start_new_session": True}
    else:
        sys.exit("launch is macOS and Windows only")
    if running():
        sys.exit("The game is already running, probably the player's: not launching")
    os.makedirs(STORE, exist_ok=True)
    # A kept copy left by a run that never quit is still the player's.
    if not os.path.exists(KEPT) and not os.path.exists(NO_SETTINGS):
        if os.path.exists(SETTINGS):
            shutil.copy2(SETTINGS, KEPT)
        else:
            open(NO_SETTINGS, "w").close()
    open(MUTE, "w").close()
    open(TEST_RUN, "w").close()
    subprocess.Popen(cmd + ["sound=false", "vid=false", "fullscreen=false"] + args,
                     env=dict(os.environ, SteamAppId=GAMES[GAME_N]["appid"]),
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, **kw)


def running():
    if WINDOWS:
        out = subprocess.run(["tasklist", "/NH", "/FI", f"IMAGENAME eq {EXE}"],
                             capture_output=True, text=True).stdout
        return EXE.lower() in out.lower()
    return subprocess.run(["pgrep", "-f", GAME], stdout=subprocess.DEVNULL).returncode == 0


def stop(force):
    """Asks the game to close (it then exits by itself), or kills it."""
    if WINDOWS:
        subprocess.run(["taskkill", "/IM", EXE] + (["/F"] if force else []), stdout=subprocess.DEVNULL)
    else:
        subprocess.run(["pkill"] + (["-9"] if force else []) + ["-f", GAME])


def quit_game():
    """Closes the game launch started and restores the player's options."""
    if not os.path.exists(TEST_RUN):
        sys.exit("No test run to quit: the game running, if any, is the player's")
    stop(False)
    for _ in range(100):
        if not running():
            break
        time.sleep(0.1)
    else:
        stop(True)
        time.sleep(1)
    if os.path.exists(KEPT):
        shutil.move(KEPT, SETTINGS)
    elif os.path.exists(NO_SETTINGS) and os.path.exists(SETTINGS):
        os.remove(SETTINGS)
    for path in (MUTE, CMD, TEST_RUN, NO_SETTINGS):
        if os.path.exists(path):
            os.remove(path)


def main(cmds):
    start = os.path.getsize(LOG) if os.path.exists(LOG) else 0
    with open(CMD, "w", encoding="utf-8") as f:
        f.write("\n".join(cmds) + "\n")
    waits = sum(int(c.split()[1]) for c in cmds if c.startswith("wait ")) / 1000
    deadline = time.time() + 3 + waits
    while time.time() < deadline and os.path.exists(CMD):
        time.sleep(0.1)
    if os.path.exists(CMD):
        sys.exit("The mod didn't pick up the commands (is the game running with the mod?)")
    time.sleep(0.5 + waits)
    with open(LOG, encoding="utf-8", errors="replace") as f:
        f.seek(start)
        sys.stdout.write(f.read())


if __name__ == "__main__":
    if sys.argv[1:2] == ["launch"]:
        game = int(sys.argv[2]) if sys.argv[2:3] and sys.argv[2] in ("1", "2", "3") else 1
        pick(game)
        launch(sys.argv[3:] if sys.argv[2:3] == [str(game)] else sys.argv[2:])
    elif sys.argv[1:2] == ["quit"]:
        pick()
        quit_game()
    else:
        pick()
        main(sys.argv[1:])
