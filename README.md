# Banner Saga Access

A screen-reader accessibility mod for The Banner Saga 1, 2 and 3, for blind
and visually impaired players, on macOS and Windows.

Status: early development. The mod loads into each game and speaks through
your screen reader (or the system voice) via Prism. The menus, saves,
dialogs, battles (war battles and the wave battles of the later games too),
conversations, travel, camps and towns, the map, the market and the Heroes
tent are playable in all three games, with descriptions of the scenes,
battlefields and portraits. The later games' Survival Mode and the third
game's Eternal Arena are covered as well. The videos of games 2 and 3 have
no descriptions yet.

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
- In games 2 and 3, Enter on a stat in a hero's details opens its talents:
  Left and Right on the talent choose one, and on Ranks spend or take back
  points. The Heroic Title button opens the titles: Left and Right choose a
  title and its rank, with what it costs in renown.
- In the third game's Arberrang chapters, the tally of days the city holds
  is read line by line as each count finishes.
- Survival Mode: the hero list says who is still to be recruited and who has
  fallen; a hero's details have Recruit Hero or Viking Funeral with the
  renown. The options menu ends with the run's progress, reloads, deaths,
  recruits and time, and each run in the profile picker has the same as its
  description. Turns there have a time limit: it is said at the start of
  each turn, with a warning at 10 seconds left.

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

- Comma, Period and Slash: the scanner. Your units, the enemies, and things on the ground (marked tiles, hazards, obstacles), nearest first. With Shift, the previous one. The order starts again from wherever the cursor moves: arrows, jumping, Space or Backspace.
- J: jump the cursor to the scanner's result.
- Space: the acting unit.
- A: the next target in range. With Shift, the previous one.
- Q: use an ability. Again: the next one. Minus and Equals change its rank once it's aimed.
- W: set a waypoint.
- E, twice: rest, end the turn, or start the battle.
- H: blow the horn, or in the third game throw the Valka Spear.
- S: who could attack this tile or unit.
- I: the unit's details.
- T: the turn order.

In the attack menu, Up and Down choose the attack, Left and Right its
willpower, and Enter attacks.

Wave battles (games 2 and 3) say the wave and the turns left at the top of
the turn order and with each new turn. When a wave is beaten the actions are
Fight and Flee (Flee asks twice). After Fight, the Roster group lists the
heroes in reserve: Enter adds one to the party, or picks one to swap with the
party member you press Enter on next; Delete takes a party member out. The
turn order says where the next wave will come from.

A large unit (a varl) moves with its north-west tile on the cursor, so it also
covers the tiles east and south of it, unless the tile says otherwise.

Developer notes are in CLAUDE.md.
