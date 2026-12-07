# Banner Saga Access

A screen-reader accessibility mod for The Banner Saga, for blind and visually
impaired players, on macOS and Windows.

Status: early development. The mod loads into the game and speaks through your
screen reader (or the system voice) via Prism. The menus, saves, dialogs and
battles are playable; the story, travel and party screens aren't done yet.

## Battle keys

The board is a flat grid: up is north, and coordinates count from 0, 0 in the
south-west corner. The cursor goes anywhere, whatever the acting unit can reach.

On the board:

- Arrows: move the cursor. With Shift, go on to the next tile that differs.
- Enter: move there, attack, choose a target, or open the acting unit's actions.
- Home or J: go to the scanner's result. End: say where it is. Backspace: go back.
- Escape: take back what you're aiming or your waypoints, else open the options.
- Tab: actions, turn order, tutorial hint, objectives, battle log.

Anywhere in a battle:

- Page Down and Page Up: scanner results, nearest first. With Ctrl, change category; with Shift, subcategory.
- Space: the acting unit.
- Comma and Period: your next unit, the next enemy. With Shift, the previous one.
- A: the next target in range. With Shift, the previous one.
- Q: use an ability. Again: the next one. Minus and Equals change its rank once it's aimed.
- W: set a waypoint.
- E, twice: rest, end the turn, or start the battle.
- H: blow the horn.
- S: who could attack this tile or unit.
- I: the unit's details.
- T: the turn order.

The game's own number keys also work: 2 for Q, 3 for A, 4 for E and 0 for H.

In the attack menu, Up and Down choose the attack, Left and Right its
willpower, and Enter attacks.

A large unit (a varl) moves with its north-west tile on the cursor, so it also
covers the tiles east and south of it, unless the tile says otherwise.

Developer notes are in CLAUDE.md.
