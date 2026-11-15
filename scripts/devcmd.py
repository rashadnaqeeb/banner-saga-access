"""Send development commands to the running mod, then print the new log lines.

  python3 -I scripts/devcmd.py next next press "wait 1500" dump

Commands: next, prev, tab, shifttab, home, end, left, right, press, escape,
where, dump, tree, reload, "key <flash.ui.Keyboard name>" (a real key event
inside the game, e.g. "key escape"), "wait <ms>". The mod polls
bsa_cmd.txt in the game's application storage directory (see
src/bsa/core/DevCommands.as), so nothing is sent to the desktop's keyboard.
"""
import os
import platform
import sys
import time

if platform.system() == "Windows":
    STORE = os.path.join(os.environ["APPDATA"], "TheBannerSaga", "Local Store")
else:
    STORE = os.path.expanduser("~/Library/Application Support/TheBannerSaga/Local Store")
CMD = os.path.join(STORE, "bsa_cmd.txt")
LOG = os.path.join(STORE, "bsa.log")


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
    main(sys.argv[1:])
