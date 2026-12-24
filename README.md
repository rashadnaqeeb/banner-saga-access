# Banner Saga Access

A screen reader mod for The Banner Saga 1, 2 and 3, on Windows and the Mac.

I've only played through the first game. Games 2 and 3 are covered, but I haven't played them. I'm releasing this for people to try out. I'll fix bugs as they're found, but I can't promise it's bug free yet.

## Installing

Install it with this installer: [Rashad's Access Mods](https://github.com/rashadnaqeeb/loadstone-registry/releases/latest).

To install by hand, download the zip from the [latest release](https://github.com/rashadnaqeeb/banner-saga-access/releases/latest). Copy the `bsa` folder from its `saga1`, `saga2` or `saga3` folder into that game's folder, then copy the files in `speech/windows` or `speech/macos` into that `bsa` folder. The game's folder is `win32` in its Steam folder on Windows, and `The Banner Saga.app/Contents/Resources` (or `2`, `3`) on the Mac. Then open `META-INF/AIR/application.xml` in the game's folder and change `app.game-saga1.air.swf` (or `2`, `3`) between the content tags to `bsa/boot.swf`.

When a game starts, the mod says whether a newer version is out. You can turn that off in the mod's settings (Ctrl+M).

## Keys

The game's tutorials teach the battle keys, reworded for the mod. F1 lists the keys for where you are. Others:

- Ctrl+M: settings, such as which parts of a control are spoken, long directions in battle, and the mod's keys. On a key, Enter sets a new one, and Backspace adds a second, clears or resets it.
- F2: describe the scene, the battlefield, or the hero you're on. In a conversation it says who stands where, and Shift+F2 describes the speaker's portrait.
- S in battle: who could attack the cursor's tile.
- Backspace in battle: back to where the cursor was before it jumped. Again: back to the jump.
- Minus and Equals: change an aimed ability's rank.
- In the Heroes tent, Delete takes a hero out of the party. In a hero's details, Page Up and Page Down go to the previous or next hero.

North on the board is the top right of the screen. Coordinates count from 0, 0 in the south-west corner.

Towns, godstones and other unique places, and unique battlefields, are described by themselves the first time you see them each launch. Camps, villages and other scenes the game reuses are described only on F2.

## Problems

Open an [issue](https://github.com/rashadnaqeeb/banner-saga-access/issues) and attach `bsa.log` from `%APPDATA%\TheBannerSaga\Local Store` on Windows, or `~/Library/Application Support/TheBannerSaga/Local Store` on the Mac (`TheBannerSaga2`, `TheBannerSaga3` for the later games).
