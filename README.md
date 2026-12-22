# Shell & Plunder

A cute, colorful, top-down naval action roguelite where **the pirates are turtles**.

You are **Captain Snap**, commanding **Old Barnacle**: a huge, sleepy sea turtle with a
wooden pirate deck, a mast and cannons built on its shell. Sail an archipelago, trade
broadsides with the **crab navy**, dodge the dive-bombing **seagull air force**, outgun rival
**frog pirates**, and someday face the **kraken**.

**Run loop:** sail out → fight ships and raid islands → collect gold → eventually sink → keep
your gold → buy permanent upgrades and new turtle crew at the **home cove** → sail
out again, stronger.

Built with **Godot 4.7** and GDScript.

## Status

**Current version: 0.2.0**, a small but complete roguelite loop. Sail with momentum and a
shifting wind, fight waves of crab navy ships, plunder their gold, and spend it at the home
cove on permanent upgrades that carry you further next time. See the [devlog](docs/devlog.md) for how each step was built.

## How to play

- The game opens in your **home cove**. Spend gold there on permanent upgrades (health, sailing
  speed, reload time and cannon damage), then press **Set sail!** to start a run.
- Raise the sails to pick up speed, and steer. Old Barnacle is big and heavy: it takes time
  to speed up, slow down and turn.
- Cannons only fire **sideways**. Turn side-on to a target, then fire the left (Q) or right
  (E) broadside. Each side reloads on its own, shown at the bottom of the screen.
- The **wind** (top right) speeds you up when it is behind you and slows you down when you
  sail into it.
- **Crab navy ships** attack in **waves**, each bigger than the last. They circle you, then
  turn side-on to fire their own broadsides. Keep moving and turn hard to make them miss.
- Clearing a wave repairs part of the hull and gives you a short break. From wave 5 on, the
  crabs also get tougher.
- Sunken crabs scatter **gold** on the water. Sail close and the coins jump aboard, but be
  quick: they blink and then sink after about 30 seconds.
- Three floating **practice barrels** near the start are there to try your aim on.
- When Old Barnacle sinks, a summary shows how the run went. All the gold you collected is
  yours to keep: it is saved the moment it comes aboard. Then it's back to the cove to
  spend it.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Raise sails (more speed) | W / ↑ | D-pad up |
| Lower sails (less speed) | S / ↓ | D-pad down |
| Steer left / right | A / D or ← / → | Left stick, D-pad left/right |
| Fire left broadside | Q | LB / LT |
| Fire right broadside | E | RB / RT |
| Return to the cove (pause screen / after sinking) | R | Back / Select |
| Pause | Esc | Start |
| In the cove: choose / press a button | Arrow keys, Enter (or the mouse) | D-pad, A |

Letter keys are bound by physical position, so they stay in the same place on any keyboard
layout.

## How to open and run

1. Install [Godot 4.7](https://godotengine.org/download) (standard version, not .NET).
2. Clone the repo:
   ```bash
   git clone https://github.com/GioRusishvili/shell-and-plunder.git
   ```
3. In the Godot Project Manager, click **Import**, select the cloned folder's
   `project.godot`, then open the project.
4. Press **F5** (or the ▶ button) to play.

From a terminal:

```bash
godot --path .        # play the game
godot -e --path .     # open the editor
```

## Roadmap

- **v0.1 (done):** sailing with momentum, wind, left/right broadsides, a crab ship enemy, HP
  and hit feedback, HUD, game over / restart / pause
- **v0.2 (done):** enemy waves, gold drops, saving, and a home cove with an upgrade shop
- **v0.3:** a procedurally generated archipelago with islands to visit
- **v0.4:** turtle crew members with abilities
- **v0.5:** shell-tuck, dive and seagull enemies
- **v0.6:** on-foot island raids

## Project layout

```
scenes/    one folder per feature: cove, player, enemies, projectiles, pickups, ui, world, effects
scripts/   shared scripts that don't belong to a single scene (components/ = reusable nodes)
data/      what things cost and do, as resource files (upgrades/)
assets/    sprites, audio, fonts
tools/     editor/dev helpers, not part of the game
docs/      devlog.md, the learning log for each development step
```
