# How Dragon Isles works

An overview of `ISLE.EXE`, written from reading its source in `src/` and its data files. Routines are named as in the
`{ FUNCTION: ISLE ssss:oooo name }` annotations and given with their address; inside a unit the Pascal identifier drops
the prefix (`eng_StartUp` is `Engine.StartUp`; only `snd_Init` and `snd_Close` are `InitSound` and `CloseSound`). Map coordinates are pixels, a map cell is 16×16 of them, and hex
numbers end in `h`. Hebrew texts are stored in CP862 in visual (reversed) order; this document quotes the English ones.

**Nothing here was confirmed by playing.** Where a statement is an argument over the code rather than something read
directly from it, it says so.

## 1. Start-up and the settings files

`entry` (`1000:c193`) runs once:

1. `eng_StartUp` (`1f50:07c5`): the heap error handler, `Randomize`, 320×240 in 256 colours (`vga_InitModeX`,
   `1d56:0000`), the keyboard handler (`kbd_Install`, `24ad:0130`), the mouse (`mou_Detect`, `242a:0069`), `SETUP.DAT`,
   the sound and its timer handler (`snd_Init`, `22ef:0d57`), `MUSIC.MBK` if there is an AdLib, the palette, the font.
2. The table of best scores (`scr_LoadScores`, `1c2a:0ab4`).
3. The pictures: 296 from `IMAGES.RSC`, 39 from `IMAGE2.RSC`. The pictures of units and dragons are copied for each
   side and painted in its colours (`CloneImages`, `1000:102b`; `eng_ColourSide`, `1f50:28c9`).
4. `Intro` (`1000:be7d`), then `MainMenu` (`1000:bcd8`), then `eng_Quit` (`1f50:0915`) with "done".

Two small files hold what lasts between runs; `docs/formats/SAVES.md` has the layouts.

- **`SETUP.DAT`** is required. Its two bytes are the language (0 English, else Hebrew) and the sound (1 AdLib, 3 none,
  else PC speaker). `SETUP.EXE` (`src/SETUP.PAS`) asks for both, in Hebrew only, and writes the file. The game never
  does.
- **`SCORE.DAT`** is optional. Without it the table has ten lines "- Empty -" with 0 points.

**Errors.** `eng_Quit` goes back to text mode, prints a message, gives back the keyboard and timer interrupts and stops.
The messages are "Error #1" (out of memory), "#2" (the scores can't be written), "#3" (more than 500 objects), "#4"
(a picture number out of range) and "#5" with a name (a missing file), each with the Hebrew word for "error".

**The intro.** The credits fade in and out over the sea (`scr_ShowCredits`, `1c2a:071d`); a dragon flies past and the
title appears (`scr_TitleScene`, `1c2a:0cd2`); four ships cross under four lines of story (`scr_SailScene`,
`1c2a:0465`). Then the game's own engine plays the invasion: four ships land on island 10 and their crews attack, for
350 turns or until a key. The first page of the story ends it.

## 2. The course of a game

```
MAIN MENU     New game   -> NewGameScreen, the story of island 1, then the islands
              Load game  -> one of five slots, then the islands
              History    -> the ten best scores
              The end    -> leaves the program
ISLAND LOOP   PlayIsland, then island + 1
              won, islands 1-8   EndOfIsland: result, bonuses, the next page of the story, the ships
              won, island 9      the ending, the scores, the main menu
              lost               the story of the defeat, the scores, the main menu
              quit               the scores, the main menu
              skipped (a cheat)  the next island, with no score and no story
```

**A new game** (`NewGameScreen`, `1000:b82f`) asks for a name of up to 12 characters, one of four flags, one of three
races and one of three levels of difficulty. The last answer is lost (defect 1). `ShufflePeoples` (`1000:0cc2`) deals
the other flags to the enemy peoples; the last people always has the fifth flag.

**Races.** The game shows portraits, not names. In the order of the screen:

- Race 0 is one technology level ahead on every island.
- Race 1 gets its units with strength half-way between the least and the best of their kind.
- Race 2 should make missiles miss one time in three. For the player it does nothing (defect 6).

**Islands** (`StartIsland`, `1000:00ea`). `EARTH.RSC` holds ten, but a game has nine: winning the ninth shows the ending
(`PlayGame`, `1000:bb85`). The tenth is the scene of the intro.

| island | name | people | money | ships | oil | healing |
|---|---|---|---|---|---|---|
| 1 | Comodo island | Iliani | $40 | 1 | 1 | |
| 2 | Gemini Isles | Hirkani | $240 | 1 | 1 | |
| 3 | Hoove Island | Hirkani | $300 | 2 | 1 | |
| 4 | Ram's bay | Hirkani | $340 | 2 | 1 | |
| 5 | Snow Isles | Simmerni | $400 | 2 | 2 | |
| 6 | Dragon Island | Simmerni | $400 | 3 | 3 | |
| 7 | Palatin Island | Gayana | $400 | 3 | 3 | 1 |
| 8 | Ivory Island | Gayana | $450 | 3 | 4 | 1 |
| 9 | Isle of Wight | Gayana | $500 | 1 | 5 | 2 |

The computer's people and buildings come from the file. The player's come by ship, but for one Cavalry that already
stands on island 4; the money is what the player starts with, and nothing is carried over from the island before. The
fountains lie at random fertile places at least 10 columns and 6 rows from the edge (`NewFountain`, `1000:0f34`).

**Landing.** A ship sails in until there is ground ahead, stays 20 turns and leaves. `LandCrew` (`1000:8103`) sets each
crew ashore: two Peasants (three on island 2) and soldiers. That is 2 Swordsmen on island 1; 3 Swordsmen and 3 Archers
on 2; 1 Swordsmen, 2 Cavalry and 2 Archers on 3 and 4; 3 Cavalry and 2 Archers on 5; 1 Cavalry, 1 Elephant and 2 Archers
on 6 and 7; the same with 2 Long Bows for the Archers on 8 and 9.

**The end of an island** (`PlayIsland`, `1000:b564`). The island is won when no object of the computer is left: unit,
building, site or claimed fountain. It is lost when, after turn 384, the player has neither a Peasant nor a Peasant's
home, whatever army is left.

**The score** (`EndOfIsland`, `1000:a7be`) of an island won is the sum of three bonuses, each divided by 3. The divisor
is 3 minus the difficulty, and that is always 0. The ninth island adds nothing: the ending comes at once.

- Time: 5000 up to 150 years on the island, after that 750000 divided by the years.
- Swordplay: 2500 × dragon fights won / all dragon fights (see defect 4).
- Humanity: always 0, because nothing ever counts it.

So an island gives at most 1666 + 833 points. When the game ends, however it ends, `scr_AddScore` (`1c2a:11d0`) puts the
score in the table and shows it, if it beats the tenth line; otherwise the main menu comes at once.

**Saved games.** `SaveGame` (`1000:5140`) writes the objects, both sides and players, the computer's plan and the
settings. The map and the dragons are not saved: `LoadGame` (`1000:5302`) first sets the island up again, so fields are
as at the start and both dragons rise at home.

## 3. One turn

`PlayIsland` makes one picture and one turn in each pass:

1. If the song has ended, start the island's song again.
2. The player's keys and buttons (`PlayerInput`, `1000:5ddc`). An open window stops the game.
3. Draw the map, everything on it and the pointer; play the one sound asked for; show the page and wait.
4. Move the animated tiles in view on (`eng_AnimateTiles`, `1f50:0b47`).
5. Unless the right Shift key is held, which halts everything below:
   - the crops grow (`eng_GrowCrops`, `1f50:0aa8`);
   - the computer plans (`ComputerTurn`, `1000:a1f8`), and the income and spending of both players start from 0;
   - every object has its turn, in the order of the table (`ObjectTurn`, `1000:8ec1`);
   - the dragons move and the view follows the player's (`MoveDragons`, `1000:aaa9`);
   - the mills pay (`PayMillBonus`, `1000:a52c`);
   - the end of the island is tested, and the year goes on.

**Time.** `eng_WaitSpeed` (`1f50:0528`) waits for two ticks of the 18.2 Hz clock since the last picture, or one tick in
"turbo time". So there are at most about 9 turns a second, or 18. A year has 64 turns: about 7 seconds, or 3.5.

| turn | year | what happens |
|---|---|---|
| 384 | 6 | from the turn after it the player can lose |
| 1920 | 30 | "The enemy is about to attack..."; the computer's money is no longer held down |
| about 2240 | 35 | the computer's first attack |
| 25600 | 400 | "The battle has lasted more than 400 years..."; the computer plans no more training buildings |

The bottom bar shows the years of the whole game, not of the island.

## 4. Objects

Everything on the map but the ground and the dragons is an object: a 44-byte record in a table of 500 (`Objects`).
`NewObject` (`1000:07bf`) takes the first free one. An object has a kind (what it is), an order (what it was told) and a
mode (what it is doing now). Owner 0 is the player, 1 the computer, 5 nobody.

| kinds | what |
|---|---|
| 0, 5, 6 | remains: a fallen site, rubble, a dying unit |
| 2 | the rear half of a ship while it lands |
| 3, 4 | a fountain nobody has claimed; a free slot |
| 8–10, 13, 14 | piece of debris or puff, missile, ball of fire, blast, ship (two objects) |
| 17 | building site |
| 18–26 | units: Peasant, Monk, Swordsmen, Cavalry, Archer, Ninja, Elephant, Battering ram, Spy |
| 27–32 | Peasant's home, Monastery, Knights' barracks, Archers' barracks, Secret service, Stables |
| 33–36 | Tower, Statue, Temple, Wind mill |
| 37, 38 | Oil fountain, Healing fountain |
| 39–41 | Castle, Fortress, Long Bow: names for menus; they become a Tower (39, 40) or an Archer (41) |

| order | meaning |
|---|---|
| 0 | none: a soldier then holds its place; a Peasant of the player stands idle, one of the computer farms |
| 1, 2 | build; work in the fields |
| 3 | attack: go after a target, or after the nearest enemy when that is gone |
| 4 | defend: hold a post, go out to an enemy within 96 pixels (Archers 48), come back |
| 6, 7 | go to a point; go to an object |
| 8 | inside a tower: not drawn, shoots or trains |
| 10, 11 | the computer's own: look for a place for a home; hold a post until the next attack |

Order 5, "Follow", is never given by the program (four units of the computer on island 3 have it in the file, and only
stand there): a unit that follows has −1 in its field `Resident` instead. Order 9, "Pray", is never given either. The
modes are the constants `MODE_…` in `src/ENGINE.PAS`; "Duch" and "Buzzer" are the authors' own words, from their debug
window.

**Distance** is the larger of the horizontal distance and twice the vertical one. Units touch at 8 or less
(`FindNearestEnemy`, `1000:2ad5`).

**Walking** (`StepObject`, `1000:2d85`) goes straight for the goal. Fertile ground, sand and shallow water can be walked
on; deep water, rock and trees can't. At an obstacle a unit turns left or right at random and follows the edge. There is
no search for a way.

## 5. Units

| unit | price | trained in | from level | hit points | strength | speed x, y |
|---|---|---|---|---|---|---|
| Peasant | | Peasant's home | | 30 | 0 | 2, 1 |
| Monk | $80 | Monastery | | 10 | 0–2 | 2, 1 |
| Swordsmen | $40 | Knights' barracks | | 40 | 3–5 | 2, 1 |
| Cavalry | $60 | Stables | | 60 | 4–7 | 6, 3 |
| Archer | $40 | Archers' barracks | | 40 | 2–3 | 2, 1 |
| Long Bow | $120 | Archers' barracks | 7 | 40 | 5 | 2, 1 |
| Ninja | $120 | Secret service | 7 | 60 | 5–8 | 4, 2 |
| Elephant | $120 | Stables | 5 | 140 | 10–17 | 2, 1 |
| Battering ram | $60 | Knights' barracks | 6 | 140 | 25–40 | 2, 1 |
| Spy | $80 | Secret service | | 50 | 3–5 | 4, 2 |

A bought unit appears on the next turn. The player can buy none, not even a Monk, while there are 25 fighting units
(all but Peasants and Monks; `ArmySize`, `1000:0af9`).

- **Tiredness** (`SoldierTurn`, `1000:895f`). Every 24 turns a soldier or an Archer loses a hit point if it is walking
  and gains one if it is not. A long march can kill. Monks, rams and Peasants neither tire nor recover.
- **Healing.** A Temple or a healing fountain of the same side heals a unit sent there at once (`GoToObject`,
  `1000:839b`). A Monk of strength 2 does the same for a unit he is sent to.
- **Training.** In a Castle a unit gains one point of strength every 128 turns and walks out when it is as strong as its
  kind can be (`TrainUnit`, `1000:88cc`). A plain Tower does not train, and Archers and rams are never trained.
- **Following.** Units that follow flash, and obey the group keys of section 13.

## 6. Buildings

| building | price | from level | hit points | upkeep a year | what it does |
|---|---|---|---|---|---|
| Peasant's home | $14 | 1 | 50, 100 or 150 | $2 | a new Peasant about every 10 years |
| Knights' barracks | $40 | 1 | 160 | $4 | trains |
| Archers' barracks | $40 | 1 | 160 | $4 | trains |
| Tower | $80 | 1 | 160 | – | holds 2 units, reach 96 |
| Stables | $100 | 2 | 160 | $4 | trains |
| Wind mill | $120 | 2 | 120 | $4 | money (section 7) |
| Monastery | $200 | 3 | 120 | $4 | trains |
| Secret service | $100 | 4 | 160 | $4 | trains |
| Temple | $200 | 4 | 120 | $4 | heals, and protects against Monks |
| Castle | $100 | 5 | 240 | – | a tower for 6 units, reach 144; trains them |
| Statue | $160 | 7 | 80 | – | its side fights without pauses near it |

- **Level.** The technology level is the number of the island, plus 1 for race 0. `ChooseBuilding` (`1000:4ba5`) offers
  the first 4, 6, 7, 9, 10, 10, 11, 11 or 11 kinds of a list. The level at the start of an island also sets the look
  and strength of the player's homes: the second kind from level 3, the third from level 7.
- **Where** (`CanBuildAt`, `1000:1f2b`). A home needs fertile ground, and no other home may stand in the 9×7 cells round
  it. Any other building can also stand on sand and in shallow water. No building may stand in the 3×3 cells round
  another.
- **Building** (`StartBuilding`, `1000:4a6f`). One Peasant builds where he stands. A site has three stages, each of 10
  turns (home, barracks, Secret service, Stables), 20 (Monastery, Tower, Castle) or 30 (Temple, Statue, Wind mill). A
  site without a builder falls back stage by stage and then disappears. Afterwards the builder farms.
- **Repair and ruin.** Every 24 turns a damaged building gains a hit point (a site or a fountain does not).
  "Ruin" turns it into a site that nobody builds on (`RuinBuilding`, `1000:6155`). Units inside a ruined building get
  out; units inside one that is destroyed die (but see defect 9).

## 7. Work and money

Money is counted in 64ths of a dollar. Since a year has 64 turns, an amount paid every turn is also the number of
dollars a year.

- **Peasants** earn $4 a year each while they work. It is the order that pays, not the harvest: sowing and reaping
  change the map and nothing else (`FarmStep`, `1000:3b5b`; `MoveOrHarvest`, `1000:3d2b`).
- **They wear out.** A Peasant dies after 640 turns of work, 10 years. Idle Peasants don't age, and don't earn.
- **Homes.** Each home sends out a new Peasant every 640 turns or so, who starts to work at once. In the long run
  that is one worker for each home, which is why the report counts $4 of "Potential" for a home.
- **Oil fountains** bring $4 a year each (defect 7).
- **Mills** bring $10 a year each, but all together at most a third of the income.
- **Upkeep** is paid by each building every turn. An owner who can't pay loses the building and is left with $1. The
  message is "Money is running out. People are starving."
- **Loot.** A Castle of the enemy that falls gives the player $50 to $499 (`BuildingStands`, `1000:473f`).

**Crops.** `eng_GrowCrops` visits every 64th cell of the map each turn, from a random one on. So a field takes a step
about once a year: three steps from sown to ripe, and one from reaped back to grass.

**Fountains** belong to nobody until something of either side comes near. One that is destroyed appears again
somewhere else, and has to be found again (`MoveFountain`, `1000:0e3f`).

## 8. Fighting

- **Hand to hand** (`FightTurn`, `1000:3855`). A stroke takes the striker's strength from the opponent. Cavalry and
  rams have one stroke, the others two, chosen at random. Before each stroke a unit waits with an even chance, but not
  near a Statue of its side (128 across, 64 down) or its side's dragon. A unit that strikes also loses 3 hit points
  every 24 turns; a wounded soldier regains one of them on the same turn.
- **Who strikes.** Swordsmen, Cavalry, Ninjas, Elephants and Spies strike units and buildings; rams strike buildings
  only. Peasants, Monks, Archers and rams don't strike back (`StandInFight`, `1000:49ab`).
- **Archers** (`MoveArcher`, `1000:3e7d`) shoot at units, never at buildings. They reach 48 pixels, or as far as the
  tower they are in. Units inside buildings can be hit too.
- **Missiles** last ten turns (`Shoot`, `1000:7ab2`). Three out of four miss a Spy and five out of six a Ninja; one in
  three misses everybody while the computer is of race 2.
- **Ninjas** (`NinjaRaid`, `1000:870a`) that reach a tower with units in it kill one of them, or two at full strength
  (8), and die.
- **Monks** convert. A soldier that touches an enemy Monk changes sides with a chance of 1 in 5 − s + 3t, where s is
  the Monk's strength and t the number of the soldier's own side's Temples, unfinished ones too. Otherwise it attacks
  the Monk. Peasants and homes can't be converted: a Monk sent to one only walks there. A converted unit keeps its
  order and target.
- **Fire** (`ExplodeAt`, `1000:7f77`). A blast takes 64 minus the distance from everything within 64 pixels, of both
  sides, but not from units inside a building. It also throws aside every dragon that flies or fights, however far away.

Below 40 hit points a building shows small cracks, below 20 large ones; homes and Statues show none.

## 9. The computer player

`ComputerTurn` runs every turn. It uses the same units and prices as the player, with help:

- **Extra income** a year: $10 on island 4 and $10 more on each island after it, so $60 on island 9. From island 3 on $8
  is added in the first year and after every 100 years.
- **A least profit** a year: nothing on island 1, $12 on 2–4, $30 on 5 and 6, $50 on 7–9. What is missing is given to
  it.
- **Stronger units**: from island 5 trained units have the mean strength of their kind, from island 8 the best.
- **A slow start**: until turn 1920 its money is set to just under $500 every turn, and it plans buildings and
  training only with $500 or more.

Each turn it does the first of these that applies:

1. The homes don't carry the spending: its money is set to $540 and a Peasant goes to build a home.
2. It has $500 and a profit of $4. With fewer than six homes: build a home.
3. A building is missing that trains one of the island's four favourite units, or Archers: build it.
4. Train: a favourite (chances 4, 3, 2 and 1 in 13) or an Archer (3 in 13).

It never plans a new Tower, Temple, Statue or Wind mill. Its Archers go to the emptiest tower with room. The others
replace guards that have died, or wait for the next attack (`FirstOrder`, `1000:7e29`). Its Monks go for the nearest
Peasant or home at once.

**Attacks** come 2 to 10 years apart. Half of them send all waiting units against one building, but rams never strike
(defect 32) (`ChooseBuildingToAttack`, `1000:593c`: near its own home, towers and fountains first, homes last, with
some chance); the other half against a farming Peasant (`RaidPeasants`, `1000:5af8`). If the next attack is more than
four years off, the music changes.

**Its dragon** joins one attack in three from island 2 on. It flies to the building attacked, or after the player's
dragon. It spits fire on the building one time in five on island 8 and one in two on island 9.

## 10. The dragons

The player is a dragon rider, and the pointer belongs to the dragon. With the keyboard the pointer is the dragon; with
the mouse the dragon flies after it, 8 pixels a turn, and the pointer stays within 100 pixels across and 64 down. The
keys speed the dragon up by one pixel a turn, to 8.

**Fire** (B) costs the player $320; the computer pays nothing. After three turns `SpitFire` (`1000:5cfe`) drops a ball
from the height of the head.

**A fight** starts when both dragons fly within 16 pixels across and 8 down of each other (`MoveDragons`). Then the left
button or Space strikes, and the right button or Enter guards.

- A strike takes a few turns. It wins if the other rider is not on guard at that moment.
- The computer guards against a strike with a chance of 2/3 on islands 2–4, 3/4 on 5 and 6 and 4/5 on 7–9. It must be
  ready at that moment. When ready, it strikes with a chance of 1/8 a turn, and after a guard with 1/2.
- If both strikes land in the same turn, the computer's counts.
- The loser falls and starts again at home, the player at once, the computer after 90 turns. A fight costs nothing and
  gives nothing but its part in the score.

On island 1 the computer's dragon is kept off the map (`SetTargetToHome`, `1000:0000`). In debug mode it is put there
the next time it is sent home.

## 11. The map and the drawing

- **Screen.** Unchained 320×240 ("Mode X"): a view of 320×192 over a bar of 320×48 with the year, four lines of
  messages and the money. Two pages alternate; each picture is drawn on the hidden one and then shown.
- **Map.** Up to 6000 cells of one byte, column by column. Each of the 219 tiles of `TERA.RSC` has a class: 0 water, 1
  rock and trees, 3 sand and shallow water, 4 fertile ground.
- **Tiles** lie in video memory behind the two pages, so `vga_DrawMap` (`1d56:00df`) copies four pixels at a time. The
  view moves by 8 pixels across and by 1 down. The full-screen scenes keep a clean backdrop in the same memory, so
  the tiles are loaded again before each island.
- **Animation.** Animated tiles have two or three pictures. `eng_AnimateTiles` writes the current one into the map.
- **Order** (`eng_DrawAll`, `1f50:1736`): the dragons' shadows, the objects sorted by the height of their feet on the
  screen, then the dragons, which are always on top.
- **Sprites** are byte images in four planes; colour 0 is not drawn. The computer's units are other copies, with palette
  entries of their own for the skin, which `eng_SetSideColours` (`1f50:05d9`) sets by race.
- **Detail** (1 to 3) sets the length of the dragons and how often wounded units puff.
- **The two area maps** count, for each cell, the buildings that close it to other buildings and to homes
  (`eng_AddBuildingArea`, `1f50:22af`; `eng_AddHomeArea`, `1f50:2376`).
- **Windows** are drawn on the hidden page and unrolled like a scroll (`eng_UnrollWindow`, `1f50:1a39`). Full screens
  run in by 80 columns, each at its own speed (`eng_RevealPage`, `1f50:1c0b`).

Formats: `docs/formats/IMAGES.md`, `TERA.md`, `EARTH.md` and `GSMALL.md`.

## 12. Sound

**Music.** With an AdLib, `snd_PlayTrack` (`22ef:0cee`) plays one of the six tracks of `MUSIC.MBK` at 96 ticks a second
on voices 0 to 7. An island has one song, and another that starts with some of the attacks:

| islands | song | attack |
|---|---|---|
| 1, 5, 6 | track 5 | track 1 |
| 2–4 | track 5 | track 0 |
| 7–9 | track 0 | track 1 |

Track 0 is also for the intro and the menu, 2 for a new game, 3 for the story, 4 for the bonuses, the scores and the
ending. The PC speaker has three tunes of its own, for full screens only (`snd_PlayTune`, `22ef:0def`; see defect 11).

**Effects** (`snd_PlayEffect`, `22ef:0529`) use the ninth AdLib voice, or a sliding tone on the speaker. By number: 0
a shot, 1 healing or conversion, 4 a dragon is beaten, 5 a stroke at a unit, a parry or the start of an island, 6 a
stroke at a building, 7 the two warnings, 9 an explosion, 10 a building falls. The game never asks for 2, 3 and 8.

Only one effect is played in a turn, the one nearest to the pointer (`RequestSoundAt`, `1000:0c2e`), unless a parry, a
beaten dragon or a warning takes its place (`RequestSound`, `1000:0ca8`). Its volume is 100
minus 1 for every 16 pixels. Below 64 it is not played, and on the speaker not at 80 or below either.

## 13. Keys and mouse

| key | effect |
|---|---|
| mouse, or the numeric keypad | fly |
| left button, Space | open the object at the pointer, or send the marked unit there; in a fight, strike |
| right button, Enter | the report on the player; in a fight, guard |
| G | mark the unit at the pointer; the next click sends it |
| Esc | unmark |
| B | spit fire ($320) |
| F, D, A, S | to the units that follow: come to the dragon, defend, attack, go free |
| M, L, O | map of the island, land use, options |
| Ctrl+K | mouse or keyboard |
| Ctrl+T, Ctrl+Y, Ctrl+D | turbo time, fast scrolls, next level of detail |
| right Shift (held) | halt the game |

**Windows** (`mou_ChooseArea`, `242a:04ca`). With the mouse: click a button, or press Esc or the right button to
leave; Space leaves too, but in the window of an object it means "Next". With the keyboard: the arrows, and Space or
Enter; Esc leaves. The letter keys don't choose buttons.

**The window of an object** (`ControlObject`, `1000:6693`) shows its state and takes one order. A Peasant has Build,
Work and Go; a Monk or a ram Follow and Go; the others Attack, Defend, Follow and Go. A training building sells units, a
tower shows who is inside. "Next" goes on to the object below. An object of the enemy shows only its name.

**Cheat and debug keys** (`PlayerInput`). They were meant to be locked: first G, E and M had to be held together, then
U, D and I. But `CheatLevel` is 2, "open", in every known copy, and nothing closes it. So these work for everybody:

| key | effect |
|---|---|
| 7 / 8 (top row) | skip the island / win the island |
| grey + | the player's money becomes $5000 |
| left Shift and grey + | technology level 9 for this island |
| 1 (top row) | the report on the computer |
| Tab | change the language; the names of the peoples stay as they were |
| W | debug mode, until the program ends |
| P | the authors' debug window for the object at the dragon |
| Ctrl+F2, in debug mode | write the objects to `lvl1.sav` … `lvl10.sav` |

In debug mode the computer stops planning, the player can't lose, and the enemy's units can be ordered about.

## 14. Defects and oddities

All found by reading the code; none has been observed in play.

1. **The difficulty is dropped.** `NewGameScreen` (`1000:b82f`) leaves the answer in a local variable and `PlayGame`
   (`1000:bb85`) sets the difficulty to 0. All three choices give the same game. The answer was meant to give the
   computer $20 more a year for each step, and the player a larger score.
2. **The cheat keys are open.** `CheatLevel` (`2690:0002`) is 2 in every copy, so a player who presses 8 by chance wins
   the island (`PlayerInput`, `1000:5ddc`).
3. **The best score gets lost.** `scr_AddScore` (`1c2a:11d0`) looks for the place of a result without a lower bound. A
   result that beats all ten lines is compared with the variables before the table. If they read as less, they become
   the first line, and the result is written over them. An argument: if DOS left zeros there, this is what always
   happens, also to the first score in an empty table. The player sees a first line with 0 points and no name.
4. **The swordplay bonus overflows.** `EndOfIsland` (`1000:a7be`) computes 2500 × fights won in 16 bits. With 14 to 26
   fights won on an island the bonus is negative, −727 at worst, and eats into the time bonus. With more it is too small
   or negative again.
5. **No building menu on island 9 for race 0.** `StartIsland` (`1000:00ea`) makes the level 10, and the table of menu
   sizes ends at 9. `ChooseBuilding` (`1000:4ba5`) finds a 0 behind it: the menu shows one button, the home, and
   choosing it does nothing. Such a player can't build on the last island.
6. **Race 2 protects the wrong side.** `Shoot` (`1000:7ab2`) gives every missile to side 0, so `ObjectTurn`
   (`1000:8ec1`) always looks at the computer's race. On islands 7–9 a third of all missiles miss, the computer's too.
   A player of race 2 has no advantage at all.
7. **The report is wrong about oil.** `DrawReport` (`1000:194f`) takes $4 for each oil fountain off "Crops", as if the
   income held it, but `ObjectTurn` adds oil to the money only. Crops, total income and profit are each shown $4 too low
   for every oil fountain.
8. **Long Bows are not kept.** `ObjectTurn` gives a trained Long Bow strength 5 and then replaces it for a player of
   race 1 (by 2) and for the computer (by 2 on island 7, 3 on 8 and 9). They pay $120 for an ordinary Archer.
9. **A ram can be lost in a tower.** A ram may enter a tower (`OrderUnitTo`, `1000:639f`), but its part of `ObjectTurn`
   has no case for being inside. An argument: when the tower falls or is ruined, the ram stays invisible, can't be
   reached, and still counts among the 25 units.
10. **The map screen divides by zero.** `ShowIslandMap` (`1000:203a`) divides by the number of homes of both sides.
    When no home is left, the M key stops the program with run-time error 200. So does loading a game saved in that
    state from the main menu, because `PlayIsland` shows the map first.
11. **Speaker settings.** `snd_Init` (`22ef:0d57`) doesn't set the music switch for the speaker, so tunes are heard only
    if the memory held something there, or after "Music On/Off". And "no sound" silences only the tunes: neither
    `snd_PlayEffect` (`22ef:0529`) nor its callers test `Silent`, so the effects are still heard.
12. **The right button's key is never set.** `mou_ChooseArea` (`242a:04ca`) returns `RightKey` (`2690:ce70`), which
    nothing writes. With 0 there the button just closes a window. With another value it could choose something.
13. **The turn counter overflows.** `Turn` is a 16-bit integer and becomes −32768 after 512 years on one island, about
    an hour at normal speed. An argument: the computer stops planning, the player can no longer lose, flags are drawn as
    fountains (`eng_DrawObject`, `1f50:0c4c`), and `eng_AnimateTiles` writes wrong tiles into the map, which stay.
14. **Years after 400.** `EnemyBuilds` is not saved, and `PlayIsland` clears it only in turn 25600 itself. After loading
    a later game from the main menu the computer may build again.
15. **Land closed after loading.** `eng_RebuildAreaMaps` (`1f50:2685`) also counts claimed fountains, which play itself
    does not, and `MoveFountain` (`1000:0e3f`) never takes them off again. An argument: the land where a fountain stood
    when a game was loaded stays closed to buildings after it is destroyed.
16. **Skin colours after loading.** A game loaded from the options menu keeps the skin colours of the game before,
    since `LoadGame` (`1000:5302`) does not set them.
17. **The map shows too much.** `ShowIslandMap` draws all fountains, also those not found yet.
18. **Somebody else's message.** `ObjectTurn` says "Money is running out" for the computer's buildings too.
19. **All raiders get one victim.** `RaidPeasants` (`1000:5af8`) never moves on from the first farmer that it finds. The
    rest of a raid depends on whom the units meet.
20. **The bonus of 24 is unreachable.** `PlayIsland` tests for island 3 and up before island 5 and up, so the later
    islands also get only $8.
21. **The last object is passed over** by `ThreatenedPeasant` (`1000:7c68`), `EmptiestTower` (`1000:7cfb`) and
    `RandomFarmer` (`1000:7d97`). The player would hardly notice.
22. **Mouse detection** (`mou_Detect`, `242a:0069`) swaps segment and offset when it looks for an empty handler, and so
    reads an unrelated byte. If that is CFh by chance, a mouse that is there is not used.
23. **The mouse is centred without a mouse.** `PlayIsland` and `MoveDragons` call `mou_Centre` (`242a:015a`) in any
    case. An argument: on a machine where interrupt 33h has no handler at all, the first island would crash.
24. **Windows without buttons.** With keyboard control `mou_ChooseArea` returns no value for them. In the name window of
    an enemy and in the debug window, Space may therefore fail to go on to the next object.
25. **Short key presses can get lost.** `kbd_TakeKey` (`24ad:0190`) looks at the keys that are down once a turn. A key
    pressed and released between two turns has no effect (an argument).
26. **Keys above 64h.** `Down` has 100 entries, but `kbd_Int9Handler` (`24ad:0000`) uses any scan code up to 7Fh. Higher
    codes write into the key queue and the variables behind it.
27. **Run-time errors.** A data file that is too short, a missing `MUSIC.MBK` (`snd_LoadSong`, `22ef:09b1`), a full
    disk while saving (`SaveGame`, `1000:5140`) and defect 10 bypass `eng_Quit`. (`SCORE.DAT` is an exception: nobody
    checks how much of it was read or written.) An argument: the screen stays in graphics mode, and the keyboard and
    timer interrupts point into a program that is gone.
28. **Edges of the area maps.** `eng_IncArea` (`1f50:2131`) clips wrongly for a building in the first row or column,
    while `eng_DecArea` (`1f50:21f0`) doesn't clip. A cell can stay closed after such a building falls. Only island 3
    has ground to build on at that edge, nine cells of its first row.
29. **The last dragon picture.** Its template is overwritten by the first group of extra pictures, so `eng_ColourDragon`
    (`1f50:29f6`) leaves that one picture in its old colours.
30. **Skipping past the end.** With the cheat key 7 island 10 can be played, without a ship for the player. After it the
    program looks for an island 11 at a position that is not in the table. An argument: this ends in a run-time error.
31. **Misprints**: "Monestry", "Sworplay skill:", "layed waste".
32. **The computer's rams do nothing.** `AttackWithReserve` (`1000:5a63`) gives rams the order to attack too, but the
    rams' part of `ObjectTurn` (`1000:8ec1`) knows only the two orders to go somewhere. The rams that the computer
    trains on islands 7 and 8 never strike a building.

**Dead code and unused data.** The Fortress is in the tables but in no menu. Kinds 7 and 11 are handled in `ObjectTurn`
and never created. `StartIsland` can set up a test island, but no call asks for it; so `TestSetup` (`1000:06c0`),
`eng_LoadLevelObjects` (`1f50:27f1`) and the start points `StartX` and `StartY` have no effect. The music never fades.
Two numbers of the computer's plan are written and never read.

## 15. Still open

These need the game running, ideally under a debugger:

- what the memory before the score table and at `RightKey` holds on real machines (defects 3 and 12);
- what the screen looks like after turn 32767 (defect 13);
- what happens after a run-time error (defect 27);
- how fast the game really runs on a machine of its time, as the waits only set an upper limit;
- what each sound effect sounds like.

And questions only the authors could answer: whether the cheat keys were left open on purpose, what would have counted
as humanity, what the races are called, and what the Fortress was for.
