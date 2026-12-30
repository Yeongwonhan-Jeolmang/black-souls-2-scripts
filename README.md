# black-souls-2-scripts

Ruby (RGSS3) scripts for **BLACK SOULS II** that make the game easier or completely effortless: God Mode, One-Hit Kill, enemies that never chase you, escapes that never fail, keeping your souls when you die, never losing SEN, endless flasks and items, upgrades without ore, skills that cost nothing, a world map, an arrow that leads you anywhere, labels on every exit, arrows over missed chests, marks on traps and deadly drops, trackers for quests, bosses and endings, notes on what a choice does, a second question before you kill someone or break a covenant, what each SEN level changes, a guide for the Chaos Dungeon, enemy HP numbers and weaknesses, damage previews, turn order, a message backlog, gear loadouts, an item giver, a soul editor, and leveling up, shopping, raising your SEN, resting and bonfire travel from anywhere.

- **43 scripts**, each works **on its own** in any combination.
- An optional **Mod Menu** (press **M**) to switch every mod and its options in-game.
- **Hotkeys** that work with or without the menu.

> Made for **BLACK SOULS II**, the full version in English (RPG Maker VX Ace; `Game.ini` says `BLACK SOULS II full ver.`). Other versions may use different scripts, events and switches, so don't use the ready-made pack on them. For the first game, see [black-souls-scripts](https://github.com/Yeongwonhan-Jeolmang/black-souls-scripts). Most of the scripts in this repo were ported from the original repo of the first game with a couple tweaks or modifications.

---

## Contents

- [Installing](#installing)
- [Hotkeys](#hotkeys)
- [Mod Menu](#mod-menu)
- [Scripts](#scripts)
- [Configuring without the menu](#configuring-without-the-menu)
- [Tests](#tests)
- [Troubleshooting](#troubleshooting)
- [License](#license)

---

## Installing

There are two ways. The quick one needs no editor and installs every mod at once; the other lets you pick which mods you want.

### First: unpack the game

The game keeps its data in **`Game.rgss3a`**, and while that file is in the folder the game reads it and ignores any loose `Data` folder. If you haven't unpacked it yet:

1. Make a copy of the whole game folder and work on the copy.
2. Unpack `Game.rgss3a` with [RPGMakerDecrypter](https://github.com/uuksu/RPGMakerDecrypter), so `Data` and `Graphics` sit next to `Game.exe`.
3. Move `Game.rgss3a` out of the folder.

**Then back up `Data/Scripts.rvdata2`**, so you can undo everything by copying it back.

### Quick: the whole pack

1. Download [`Scripts.rvdata2`](Scripts.rvdata2) from this repository.
2. Copy it into the game's `Data` folder, replacing the file there.
3. Start the game from `Game.exe`.

**God Mode starts switched on.** Press **F7** to turn it off, or **M** for the Mod Menu.

### Pick your own: the editor

You need the **RPG Maker VX Ace** editor and a `Game.rvproj2` in the game folder. If there isn't one, make a text file with that name containing only `RPGVXAce 1.00`, then double-click it.

1. Open the **Script Editor** (F11 in the editor).
2. Scroll to the bottom of the list on the left. For each script you want:
   - right-click **Main** → **Insert**,
   - give the new slot a name (e.g. `God Mode`),
   - open the matching file from [`scripts/`](scripts) and paste its whole contents into the slot.
3. If you use [`ModMenu.rb`](scripts/ModMenu.rb), make it the **last** slot, directly above **Main**.
4. Click **OK**, save the project (Ctrl+S), and start the game from `Game.exe`.

Order doesn't matter for the other scripts.

### Uninstalling

Restore your backed-up `Scripts.rvdata2`, or delete a script's slot in the Script Editor.
Mod settings are saved in `ModToggles.dat` in the game folder; delete it to reset every setting.

---

## Hotkeys

| Key | Without Shift | With Shift |
|---|---|---|
| **F3** | Item Giver | Quest Tracker |
| **F4** | Stealth Mode on/off | — |
| **F6** | Chest Finder | — |
| **F7** | God Mode on/off | Ending Tracker |
| **F8** | One-Hit Kill on/off | Boss Tracker |
| **F11** | Bonfire Teleport | Soul Editor |
| **N** | World Map | — |
| **R** | Route Finder | — |
| **L** | Message Backlog | — |
| **U** | Level Up Anywhere | — |
| **T** | Loadouts: next set | Loadouts: list |
| **B** | Shop Anywhere | — |
| **E** | SEN Anywhere | — |
| **G** | SEN Lens | — |
| **I** | Enemy Weaknesses (in battle) | — |
| **M** | Mod Menu | — |
| **Alt+Enter** or **F5** | Borderless Fullscreen | — |

- A hotkey only works if its script is installed.
- **To change one**, open the Mod Menu, go to the mod, press **→** for its options and pick **Hotkey**. Letters, digits and F keys work, except the ones the game uses itself. Mods opened with Shift keep needing Shift. "All hotkeys as they came" is under **Hotkeys**.
- God Mode, One-Hit Kill and Stealth Mode show a short on/off banner.
- Enemy Weaknesses works in battle, while you choose what to do. The other screens open on the map, but not during cutscenes or conversations. The Message Backlog does open during conversations.
- The Mod Menu's **Hotkeys** setting turns all of these off except **M** and Borderless Fullscreen's, if you'd rather use only the menu.

---

## Mod Menu

[`ModMenu.rb`](scripts/ModMenu.rb) adds one screen for every mod.

| Key | Action |
|---|---|
| Enter | Switch the selected mod on/off, or open a tool |
| → or Shift | Open that mod's options (mods marked **›**) |
| Q / W (or Page Up / Page Down) | Other group: All, Cheats, Story, Battle, Map, Tools, Presets |
| Esc | Back / close |

**Presets** switch many mods at once:

| Preset | What it does |
|---|---|
| Normal | How the mods start: no cheats, everything else on |
| Plain game | Every mod off that can be switched |
| Cheats | Normal, with all the cheats on |
| My preset 1 and 2 | Your own: Enter saves what's on now, and later brings it back. → to save over it or empty it |
| Undo | Back to how it was before the last preset |

They leave options, No H-Scenes, Borderless Fullscreen and the hotkeys as they are.

- A mod whose script is missing shows greyed out as **not installed**, and selecting it does nothing.
- Settings are saved in `ModToggles.dat`, so they're the same in every save file and survive restarts.
- With the menu installed, **Keep Souls, Always Escape, Infinite Flasks, Infinite Items, Free Skills, No Cooldowns, No SEN Loss, Free Upgrades, Skeleton Key and Keep Everything start off** until you switch them on. Without the menu they're on as soon as they're installed.

---

## Scripts

### Cheats

| Script | What it does | Menu options |
|---|---|---|
| [God Mode](scripts/GodMode.rb) · F7 | No damage, debuffs or harmful statuses for your party, companions included, and no damage from traps on the map. You can't lose a battle while it's on, so anything the game only shows after a lost battle won't happen. Deadly drops put you back where you were standing, and pendulums can't hurt you. Deaths that belong to the story, or that you choose yourself, still happen. Madness from your own items still works, without costing HP. | Block MP damage · Block TP damage · Safe falls: off to die from drops and pendulums as normal · On/off banner |
| [One-Hit Kill](scripts/OneHitKill.rb) · F8 | Your attacks defeat enemies in one hit. Bosses still play their phase changes and last words first, so a boss with a second form takes a hit per form. | Never miss · On/off banner |
| [Keep Souls](scripts/KeepSouls.rb) | You don't drop your souls when you die, also when you're carried off to the Slaughterhouse. Souls you dropped earlier stay where they are, so you can still collect them. | — |
| [Always Escape](scripts/AlwaysEscape.rb) | Escaping from a battle always works. Fights where the game doesn't let you run (bosses, story fights) stay as they are. | — |
| [Infinite Flasks](scripts/InfiniteFlasks.rb) | Herb Flasks and Herb Flasks (M) never run out, up to the number a bonfire gives you. | Only refill after battle: flasks are used up as normal, but you get them all back after each battle |
| [Infinite Items](scripts/InfiniteItems.rb) | Using an item doesn't use it up: herbs, bombs, resins, Homeward Bonedust and so on. Items the story takes from you, or that you sell or trade, still go. So do the souls that ask how many you want to use, like the Green Soul. | Souls and boosts too: also the other souls, permanent stat boosts and scrolls (off by default, because one soul would then be endless souls) |
| [Free Skills](scripts/FreeSkills.rb) | Your skills and spells cost no MP, and no HP for the few that take some of yours. Works for companions too, not for enemies. | — |
| [No Cooldowns](scripts/NoCooldowns.rb) | Your skills never have to cool down, so you can use the same one every turn. Works for companions too, not for enemies. | — |
| [No SEN Loss](scripts/NoSenLoss.rb) | Killing people, breaking things and everything else that lowers your SEN no longer does. You can still lower it yourself with a Black Soul, the Girl's Photo, Blackwell's Blood Vial or the Gear of Madness, and a few story scenes still set it to 0. Turn it off if you want the Nightmare Spirits, the talks at 0 SEN, or endings E, F and G: they need low SEN. | Items still cost SEN |
| [Free Upgrades](scripts/FreeUpgrades.rb) | Reinforcing weapons takes no ore, at every level. You still need the weapon itself. | — |
| [Skeleton Key](scripts/SkeletonKey.rb) | Doors that need a Master Key open without one, and keys are never used up. The Route Finder counts these doors as open. | — |
| [Keep Everything](scripts/KeepEverything.rb) | New Game Plus no longer takes your tales, the Train Ticket, Edith's Ring and the Rings of Avarice. Tales you returned to the Fairy Tale Archive come back to your bag. Still taken, because having them early would change the story: the Gate Pass, Blackwell's Letter, Carnacki's Notebook, the tale of the Snow Girl, Drink Me, Eat Me and the Lamp Sparks. Switch it on before you start New Game Plus. | Tales · Key items · Rings of Avarice |

### Story

| Script | What it does | Menu options |
|---|---|---|
| [Quest Tracker](scripts/QuestTracker.rb) · Shift+F3 | Your SEN, deaths and how far the story is, plus warnings about things you're about to lose for good and how to avoid it. The first page, "What now?", puts together your next main boss and two others, urgent warnings, lost souls and tales you can get or return. A banner on the map tells you when one turns urgent. Also lists your covenants and what the next level costs, where to find each of the 31 tales for the Fairy Tale Archive, and the talks you can only have at 0 SEN. Press Enter on a tale or a talk to have the Route Finder lead you there. Contains spoilers. | Warnings on the map |
| [Boss Tracker](scripts/BossTracker.rb) · Shift+F8 | A checklist of every boss, the Nightmare Spirits and people you can fight included: where, beaten or not, HP at your difficulty, weaknesses, resistances and sure drops. Press Enter on one for "Am I ready?": about how many turns you need, how hard it hits you, what it does after charging and whether you should win, plus everything you own that hits its weakness. Enter again has the Route Finder lead you there. The Chaos Dungeon's bosses aren't in it. Contains spoilers. | — |
| [Ending Tracker](scripts/EndingTracker.rb) · Shift+F7 | All eight endings, A to H: what each needs, what you're missing, and whether you've locked yourself out. Contains spoilers. | — |
| [Choice Notes](scripts/ChoiceNotes.rb) | Shows what the choice under the cursor does before you pick it: SEN, souls and items, covenants, someone who's lost, fights, and endings it leads to or locks you out of. Read from the game's own events and your save, up to the next choice. Choices that lead to an H-scene have no note. Contains spoilers. | Endings · No spoilers (only costs, SEN and fights) |
| [Kill Confirm](scripts/KillConfirm.rb) | Picking "Kill" in a conversation asks "Are you sure?" first, with the cursor on "No". Where the game already asks a second time, it doesn't ask again. It also asks for other choices that lose someone for good, like "Finish him off", and says who. | — |
| [Covenant Guard](scripts/CovenantGuard.rb) | Before a choice breaks a covenant you've made, it says whose and which level you'd lose, and asks if you want to go on. If a fight comes first, it counts what happens when you win. With Kill Confirm you're only asked once. | — |
| [No H-Scenes](scripts/NoHScenes.rb) | Skips every H-scene and removes the choices that lead to one. Works on any save, whatever you answered when you made your character. No ending is lost: a few choices that also move the story on stay under another name, like "Stay with her" for ending A. Skipped scenes are still unlocked in the Room of Reminiscence, also those behind a removed choice, and inside the room everything works as usual. The "Rape" choice has its own setting: hidden completely, greyed out so it can't be picked, or off, which leaves it as the game has it (the scene is still skipped). | Remove choices · "Rape" choice: Hidden / Greyed out / Off |

### Exploring

| Script | What it does | Menu options |
|---|---|---|
| [Stealth Mode](scripts/StealthMode.rb) · F4 | Enemies on the map never notice you, run at you or follow you, the invading spirits included, and they can't start a fight by moving into you. Walking into one yourself still starts the fight. No step limit. Bosses and scripted ambushes aren't affected, and people who react to Unseen Pepper still want the real item. | No enemy bumps · See-through look · On/off banner |
| [Chest Finder](scripts/ChestFinder.rb) · F6 | Bouncing arrows over every unopened chest (gold) and every glowing pickup and unsearched corpse (blue) on the map you're in, and a counter of how many are left with the distance to the nearest. F6 opens a list of every zone and what's still there. With Route Finder installed, press Enter on "Nearest one I'm missing" and it leads you there, or press Enter on a zone for the nearest one in that zone. In the Chaos Dungeon it covers the floor you're on, with a red arrow over a chest that has turned into a Mimic. | Arrows on the map · Counter · Nearest one |
| [World Map](scripts/WorldMap.rb) · N | The whole game on one map, with a marker where you are, every exit, and the chests and pickups you still need; the ones you've taken are ticked off. Press Enter on an area to see it up close, drawn from your game's own graphics, and Enter there to have the Route Finder lead you to it. The areas of the endings stay hidden until you're in one. The Chaos Dungeon's floors aren't on it. | Chests and pickups · Ending areas (spoilers) |
| [Route Finder](scripts/RouteFinder.rb) · R | Pick a zone, bonfire, boss or tale and a green arrow leads you there, exit by exit. The Tales page lists what the Fairy Tale Archive is missing, the nearest first, with how to get it and what you get for returning it; once you have a tale, the arrow leads you to its shelf. It knows which doors are open in your save, and the elevators, bridges and rings you need; if the way is closed it says where and what's missing. The arrow points straight at the next exit, so you still find your own way around walls. Places you can only leave by bonfire tell you which one to warp to. After you die, it can lead you back to your souls. | Arrow · Line at the bottom |
| [Trap Warnings](scripts/TrapWarnings.rb) | Marks what can kill or hurt you when you get close: deadly drops and pendulums in red, blades and hidden floor traps in orange. Drops aren't marked while you wear the Cheshire Cat's Ring, because you survive them with it. | Deadly drops · Traps · Distance: 3, 5 or 8 steps, or the whole screen |
| [Lost Souls Marker](scripts/LostSouls.rb) | After you die, a line at the bottom says how many souls you left and where, and on that map a blue arrow points to them. Some areas have no spot to pick them up; the line then says they're gone for good. | Line at the bottom · Arrow · Guide me right away (with Route Finder) |
| [SEN Lens](scripts/SenLens.rb) · G | Shows what SEN changes on the map you're on: who's there, who won't talk to you, who attacks you and who's gone, with more than 70 SEN, at 70, at 30 and at 0. Goes by your save, so people who died or moved on aren't listed. With Route Finder installed, Left/Right shows the whole area. | — |
| [Chaos Dungeon Helper](scripts/DungeonHelper.rb) | In the Chaos Dungeon, a box shows your floor and depth, how much stronger the enemies are, and whether the next floor can get harder. Also who's on this floor (the merchant, a book, a Ravenous Mimic...), how many chests are left, and the way to the lever and the door, with a warning if a boss is behind it. You can stop the depth from rising, or make it rise as soon as it can. | Depth: As the game / Never rises / Always rises · Who's on this floor · Way to the door |
| [Mansion Clock](scripts/MansionClock.rb) | In the Liddell house, shows the day, the steps until night or morning, and which rooms have something you haven't read yet at this time of day. The daughters' bedrooms aren't in the list. | Rooms with something new |
| [Exit Labels](scripts/ExitLabels.rb) | A label shows where a door, path or map edge leads when you get close: "To Lutwidge Town". It follows the story, so an exit that changes gets the right name. Warps you choose from a menu have no label. | Same-zone exits: also label exits that stay in the same zone |

### Display

| Script | What it does | Menu options |
|---|---|---|
| [Enemy HP Display](scripts/EnemyHPDisplay.rb) | Shows HP numbers on the enemies' HP bars in battle. Very large numbers are shortened to fit. Status icons show how many of that enemy's turns they still last; no number means it doesn't wear off by itself. Two enemies have no bar in the game, and get no number either. | Number style: HP / max, HP, or % · Turns of statuses |
| [Enemy Weaknesses](scripts/EnemyWeakness.rb) · I | Shows what an enemy is weak to, resists and is immune to, and which statuses work on it, while you pick a target. That includes attacks made against beasts, or against someone who's asleep, bleeding, stunned or poisoned. When an enemy is charging a big attack, a line tells you to use Break now, or that Break won't work on that one. Press I while choosing what to do to look at the enemies one by one. In the skill list, "Weak" stands next to your skills that hit a weakness. | While picking a target · Statuses · In the skill list |
| [Damage Preview](scripts/DamagePreview.rb) | While you pick a target, shows how much your attack, skill or item will do to that enemy, whether it would kill it, and the chance to hit and to do a critical hit. Attacks that hit everyone show it while they're selected in the list. While you choose what to do, a line shows the strongest attack the enemies can do next and how many of those you can take. Uses the game's own damage formulas, piercing and guard-breaking included. If a boss has another form after this one, it says so. Also shows how much a healing skill or item heals, and how much of it is wasted. | Attacks on everyone · Chances · Healing |
| [Turn Order](scripts/TurnOrder.rb) | Shows who acts next while you choose what to do, and how many turns you have before a charged big attack: you in green, enemies in red, grey if they can't move. Worked out from the gauges the game uses instead of turns, as things are now. Marks the enemy turns before your next one and counts what they'll do in them ("3 hits before you"); an enemy that acts twice in a turn counts twice, and may do something else than attack. | Hits before you |
| [Borderless Fullscreen](scripts/BorderlessFullscreen.rb) · Alt+Enter, F5 | Fills the screen with a borderless window. Your screen keeps its resolution and other windows stay as they are. Replaces the game's own Alt+Enter, which switches the whole screen to 640x480. If the game *starts* in the old fullscreen, this leaves it and goes borderless; to skip the blink that causes, press F1 and turn off "Launch in Full Screen". Writes what it did to `BorderlessFullscreen.log` in the game folder. | Start in fullscreen · Keep the shape (black sides; off stretches the picture) · Sharp pixels (exactly 2x or 3x the size, so letters stay even; off fills the height) |
| [Message Backlog](scripts/MessageBacklog.rb) · L | Scroll back through the last 300 messages and the choices you made, also in the middle of a conversation. It's kept in your save. | Keep new messages · Faces · Battles too |

### Tools

| Script | What it does | Menu options |
|---|---|---|
| [Item Giver](scripts/ItemGiver.rb) · F3 | Give yourself items, souls, boss souls, ore, spells, weapons (every upgrade level), armor and rings. Story items are left out, because having them early can skip or change events. | Story items (risky): adds a tab with the fairy tales, quest items and story rings |
| [Soul Editor](scripts/SoulEditor.rb) · Shift+F11 | Add, remove or set your souls by any amount. Type the number or change it digit by digit; a preview shows the result first. Capped at the game's maximum of 99,999,999. Banked souls aren't touched. | — |
| [Bonfire Teleport](scripts/BonfireTeleport.rb) · F11 | **Rest here** heals and cures your party and refills your flasks, wherever you are. Below it, travel to any of the 36 bonfires you've lit. You arrive where the game's own warp puts you, and that bonfire becomes your respawn point. | Rest here |
| [SEN Anywhere](scripts/SenAnywhere.rb) · E | Raise your SEN from wherever you are with Prescription Drugs, 30 SEN each: first the ones you have, then new ones for the shop's price of 1,000 souls. To buy, you must have opened a shop that sells them (the doll in the Mental Ward or the Old Sheep), and one of the two must still be around. With the Gear of Madness you can also set your SEN to 100 or 0. | Without a seller |
| [Shop Anywhere](scripts/ShopAnywhere.rb) · B | Open the shops of the 18 sellers from wherever you are, with their own goods and prices. Some are listed once you've talked to them or made a covenant, the others after you've opened their shop once with the mod installed. "Find an item..." lists everything they sell and who sells it cheapest. Mabel's shops in the Chaos Dungeon aren't in it. | Gone sellers too: also those who died, left or won't talk to you |
| [Level Up Anywhere](scripts/LevelAnywhere.rb) · U | Offer souls and level up without going back to Node or Mabel. Shows the cost, your new stats and the skills you'd learn before you pay. Same prices as in the game. Also works if Node is dead or won't talk to you. | — |
| [Loadouts](scripts/Loadouts.rb) · T | Five sets of your weapon, shield, head, body and rings. T puts on the next one, Shift+T opens the list to save, change or clear them. Each set can also leave Techniques out of your list in battle; you can still use them all with another set. Follows reinforced gear, and tells you what you don't have anymore. With Boss Tracker, "Suggest for a boss..." puts together your best gear against the boss you pick. Only for your own character. | — |

### Mod Menu

| Script | What it does |
|---|---|
| [Mod Menu](scripts/ModMenu.rb) · M | One screen to switch every mod and its options, and open the tools. Install it last. |

---

## Configuring without the menu

Every script starts with a settings block you can edit in the Script Editor:

```ruby
module OneHitKill
  TOGGLE_KEY    = :F8
  START_ENABLED = false
  ALWAYS_HIT    = true
  ...
```

- `START_ENABLED` is whether God Mode, One-Hit Kill or Stealth Mode is on the very first time; after that your last choice is kept.
- `ENABLED = false` turns No H-Scenes, Choice Notes, Exit Labels, Enemy HP Display, Enemy Weaknesses, Damage Preview, Turn Order, Kill Confirm, Covenant Guard, Lost Souls Marker, Trap Warnings, Chaos Dungeon Helper, Mansion Clock, Free Skills, No Cooldowns, Infinite Items, Keep Souls, Always Escape, Infinite Flasks, No SEN Loss, Free Upgrades, Skeleton Key or Keep Everything off without removing it.
- Without the Mod Menu, hotkeys are set by `TOGGLE_KEY` (`:F7`, `:F8` or a Windows virtual-key code), `OPEN_KEY` or `SWAP_KEY` (Windows virtual-key codes).
- When the Mod Menu is installed, anything changed in the menu takes priority over these values.

---

## Tests

[`debug-dev/`](debug-dev) holds the setup used to test the mods without opening the game, and the tool that builds `Scripts.rvdata2`. You don't need it to play.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| None of the mods do anything | `Game.rgss3a` is still in the game folder, so the game ignores your `Data` folder. Move it out (see [Installing](#first-unpack-the-game)). |
| A hotkey does nothing | Make sure the game window is focused and the script is installed. In the Mod Menu, check **Hotkeys** is ON. Screens don't open during cutscenes or conversations. |
| Bonfire Teleport shows no bonfires | You haven't lit one yet, or the game isn't allowing travel: you're on a Chaos Dungeon run, or in the prologue, an ending, a route whose bonfires have no Warp, or a scripted room. You can still rest. |
| A mod seems stuck on or off | Check it in the Mod Menu, or delete `ModToggles.dat` to reset all settings. |
| Error when the game starts | Check every script was pasted completely and that `Mod Menu` is the last slot above **Main**. |

---

## Notes

- Scripts hook into the game's existing code without replacing it, so the game's own features keep working.
- This is a fan project and isn't affiliated with the developers of BLACK SOULS II. Apart from `Scripts.rvdata2`, which is the game's own script list with the mods added, the repository contains no game files.

## License

[MIT](LICENSE) © 2026 Rim Kyung-Mi & Qin Yuji
