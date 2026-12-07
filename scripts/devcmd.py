"""Send development commands to the running mod, then print the new log lines.

  python3 -I scripts/devcmd.py next next press "wait 1500" dump

  python3 -I scripts/devcmd.py launch    start the game muted, in a window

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
import time

if platform.system() == "Windows":
    STORE = os.path.join(os.environ["APPDATA"], "TheBannerSaga", "Local Store")
else:
    STORE = os.path.expanduser("~/Library/Application Support/TheBannerSaga/Local Store")
CMD = os.path.join(STORE, "bsa_cmd.txt")
LOG = os.path.join(STORE, "bsa.log")
MUTE = os.path.join(STORE, "bsa_mute")


APP = os.path.expanduser("~/Library/Application Support/Steam/steamapps/common/tbs/The Banner Saga.app")


def launch(args):
    """Starts the game in a window, sound and videos off, with the mod's speech muted.

    The saved audio and fullscreen options aren't touched.

    Runs the game's launcher directly, as Steam asks before passing arguments
    on. SteamAppId keeps the game from restarting itself through Steam, which
    must be running.
    """
    if platform.system() != "Darwin":
        sys.exit("launch is macOS only so far")
    open(MUTE, "w").close()
    subprocess.Popen([os.path.join(APP, "Contents", "MacOS", "The Banner Saga"), "sound=false", "vid=false",
                      "fullscreen=false"] + args,
                     env=dict(os.environ, SteamAppId="237990"), start_new_session=True,
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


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
        launch(sys.argv[2:])
    else:
        main(sys.argv[1:])
