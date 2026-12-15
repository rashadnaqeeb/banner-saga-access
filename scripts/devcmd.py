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

GAMES = {
    1: {"name": "The Banner Saga", "folder": "tbs", "store": "TheBannerSaga", "appid": "237990"},
    2: {"name": "The Banner Saga 2", "folder": "tbs2", "store": "TheBannerSaga2", "appid": "281640"},
    3: {"name": "The Banner Saga 3", "folder": "tbs3", "store": "TheBannerSaga3", "appid": "485460"},
}


def store(n):
    if platform.system() == "Windows":
        return os.path.join(os.environ["APPDATA"], GAMES[n]["store"], "Local Store")
    return os.path.expanduser(f"~/Library/Application Support/{GAMES[n]['store']}/Local Store")


# Written by launch, so quit never closes a game the player started.
def test_run(n):
    return os.path.join(store(n), "bsa_test_run")


def pick(n=None):
    """Sets the paths for game n, else for the game a launch started, else game 1."""
    global GAME_N, STORE, CMD, LOG, MUTE, SETTINGS, KEPT, GAME, TEST_RUN, APP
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
    GAME = GAMES[n]["name"] + ".mach0"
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
    if platform.system() != "Darwin":
        sys.exit("launch is macOS only so far")
    if running():
        sys.exit("The game is already running, probably the player's: not launching")
    # A kept copy left by a run that never quit is still the player's.
    if os.path.exists(SETTINGS) and not os.path.exists(KEPT):
        shutil.copy2(SETTINGS, KEPT)
    os.makedirs(STORE, exist_ok=True)
    open(MUTE, "w").close()
    open(TEST_RUN, "w").close()
    subprocess.Popen([os.path.join(APP, "Contents", "MacOS", GAMES[GAME_N]["name"]), "sound=false", "vid=false",
                      "fullscreen=false"] + args,
                     env=dict(os.environ, SteamAppId=GAMES[GAME_N]["appid"]), start_new_session=True,
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def running():
    return subprocess.run(["pgrep", "-f", GAME], stdout=subprocess.DEVNULL).returncode == 0


def quit_game():
    """Closes the game launch started and restores the player's options."""
    if not os.path.exists(TEST_RUN):
        sys.exit("No test run to quit: the game running, if any, is the player's")
    subprocess.run(["pkill", "-f", GAME])
    for _ in range(50):
        if not running():
            break
        time.sleep(0.1)
    else:
        subprocess.run(["pkill", "-9", "-f", GAME])
        time.sleep(1)
    if os.path.exists(KEPT):
        shutil.move(KEPT, SETTINGS)
    for path in (MUTE, CMD, TEST_RUN):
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
