# Shell & Plunder

A cute, colorful, top-down naval action roguelite where **the pirates are turtles**.

You are **Captain Snap**, commanding **Old Barnacle**: a huge, sleepy sea turtle with a
wooden pirate deck, a mast and cannons built on its shell. Sail an archipelago, trade
broadsides with the **crab navy**, dodge the dive-bombing **seagull air force**, outgun rival
**frog pirates**, and someday face the **kraken**.

**Run loop:** sail out → fight ships and raid islands → collect gold → eventually sink → keep
part of the gold → buy permanent upgrades and new turtle crew at the **home cove** → sail
out again, stronger.

Built with **Godot 4.7** and GDScript.

## Status

**Current version: 0.1.0-dev.** Project setup is done; the v0.1 sailing-and-combat prototype
is in progress. See the [devlog](docs/devlog.md) for step-by-step progress.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Raise sails (more speed) | W / ↑ | D-pad up |
| Lower sails (less speed) | S / ↓ | D-pad down |
| Steer left / right | A / D or ← / → | Left stick, D-pad left/right |
| Fire left broadside | Q | LB / LT |
| Fire right broadside | E | RB / RT |
| Restart (game over / pause screen) | R | Back / Select |
| Pause | Esc | Start |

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

- **v0.1:** sailing with momentum, wind, left/right broadsides, a crab ship enemy, HP and hit
  feedback, HUD, game over / restart / pause
- **v0.2:** enemy waves, gold drops and an upgrade shop between runs
- **v0.3:** a procedurally generated archipelago with islands to visit
- **v0.4:** turtle crew members with abilities
- **v0.5:** shell-tuck, dive and seagull enemies
- **v0.6:** on-foot island raids

## Project layout

```
scenes/    one folder per feature: player, enemies, projectiles, ui, world, effects
scripts/   shared scripts that don't belong to a single scene (components/ = reusable nodes)
assets/    sprites, audio, fonts
tools/     editor/dev helpers, not part of the game
docs/      devlog.md, the learning log for each development step
```
