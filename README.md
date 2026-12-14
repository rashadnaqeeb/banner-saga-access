# Banner Saga Access

A screen-reader accessibility mod for The Banner Saga, for blind and visually
impaired players, on macOS and Windows.

Status: early development. The mod loads into the game and speaks through your
screen reader (or the system voice) via Prism. The menus, saves, dialogs,
battles, conversations, travel, camps and towns, the map, the market and the
Heroes tent are playable; war battles and the end-of-chapter screens aren't
done yet.

## Everywhere

- F1: the keys that work where you are, one group per kind. F1 or Escape closes it.
- Ctrl+M: the mod's settings. For now these choose which parts of a control
  are spoken: its type, value, selected state, unavailable state, position
  and description; and, for battles, Long directions ("3 north, 4 west"
  rather than "3n, 4w", off by default). Ctrl+M or Escape closes them.

## Outside battles

Lists work the same everywhere: Up and Down move, Tab and Shift+Tab move
between groups, Enter chooses, Escape goes back.

- Conversations read like a transcript. Each new line is spoken as it
  appears; Down reaches the answers or Continue, Up reads back what was said.
- Towns and camps list the places you can go and the heroes you can talk to,
  then the caravan's status (days, supplies, renown, people, morale), then
  the travel bar's buttons. Changes to the caravan are spoken as they happen.
- The map lists every location nearest to your caravan first, with its
  direction and distance; Enter reads its lore.
- In the Heroes tent, Space adds a hero to the party or takes them out,
  Delete takes a party member out, and Shift+Up and Shift+Down move a party
  member earlier or later in the turn order. Enter opens a hero's details,
  where Left and Right on a stat spend or take back points, and Page Up and
  Page Down go to the previous or next hero.
- In the market, Left and Right on Buy supplies change how many to buy.

## Battle keys

The board is a flat grid: up is north, and coordinates count from 0, 0 in the
south-west corner. The cursor goes anywhere, whatever the acting unit can reach.

On the board:

- Arrows: move the cursor.
- Enter: move there, attack, choose a target, or open the acting unit's actions.
- Backspace: go back to where the cursor was before it jumped with J, Space, A, or Enter in the turn order. Again: back to the jump.
- Escape: take back what you're aiming or your waypoints, else open the options.
- Tab: actions, turn order, tutorial hint, objectives, battle log.

Anywhere in a battle:

- Comma, Period and Slash: the scanner. Your units, the enemies, and things on the ground (marked tiles, hazards, obstacles), nearest first. With Shift, the previous one. The order is kept while you jump and starts again from wherever you move the cursor yourself.
- J: jump the cursor to the scanner's result.
- Space: the acting unit.
- A: the next target in range. With Shift, the previous one.
- Q: use an ability. Again: the next one. Minus and Equals change its rank once it's aimed.
- W: set a waypoint.
- E, twice: rest, end the turn, or start the battle.
- H: blow the horn.
- S: who could attack this tile or unit.
- I: the unit's details.
- T: the turn order.

In the attack menu, Up and Down choose the attack, Left and Right its
willpower, and Enter attacks.

A large unit (a varl) moves with its north-west tile on the cursor, so it also
covers the tiles east and south of it, unless the tile says otherwise.

Developer notes are in CLAUDE.md.
