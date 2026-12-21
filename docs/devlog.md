# Shell & Plunder: devlog

A learning log: one entry per development step, covering what was built, the Godot concepts
it uses, the key files and what to understand before moving on. Newest entries at the bottom.

---

## Step 0: Project setup (2026-12-21)

### What was built

- A git repository with the author identity set **locally** for this repo, plus
  `.gitignore`, `.gitattributes` and `.claude/settings.json`.
- The Godot project: `project.godot`, a turtle `icon.svg` and a placeholder main scene
  (`scenes/world/main.tscn`) that shows a "setup complete" message.
- **Input Map actions** for every control (keyboard and gamepad).
- **Named 2D physics layers**: player, enemy, player_projectile, enemy_projectile, world.
- The folder skeleton, `README.md` and this devlog.
- `tools/resave_scenes.gd`, a small command-line helper that re-saves hand-written scenes
  the way the editor would.

### Decisions

- **Sails are discrete levels** (Furled → Half → Full): W/S change the level once per press.
- **When a crab ship sinks** in v0.1, another one sails in after a short delay, and a "ships
  sunk" counter tracks your score.
- **Restart (R)** only works on the game-over and pause screens, so a stray key press can't
  end a run.
- **Compatibility renderer** (OpenGL): light, works on nearly any GPU, required for web
  exports; switchable later in Project Settings.

### Concepts

- **Project and `project.godot`.** A Godot project is a folder with a `project.godot` file
  at its root. That file stores every Project Setting as text. Inside the game, `res://`
  means "the project folder", so `res://scenes/world/main.tscn` is
  `scenes/world/main.tscn` in the repo.
- **Scenes and nodes.** Everything in Godot is a tree of **nodes**: small objects with one
  job each (draw a shape, play a sound, detect a collision). A **scene** (`.tscn`) is a
  saved tree of nodes that you can reuse, like a prefab or blueprint. The **main scene** is
  the one that runs when you press F5.
- **Input Map actions.** Code asks "is `fire_left` pressed?" instead of "is Q pressed?".
  The Input Map (Project Settings → Input Map) links each action to keys and gamepad
  buttons, so controls can be rebound without touching code. The letter keys use
  **physical** keycodes: the key's *position* on the keyboard, not the letter printed on it,
  so WASD stays in the same place on any layout.
- **Collision layers and masks.** Every physics object has a **layer** (what it *is*) and a
  **mask** (what it *detects*). A player cannonball is on `player_projectile` and masks
  `enemy`, so it hits enemies and flies straight through the player's own ship. Naming the
  layers makes the Inspector show "enemy" instead of "Layer 2".
- **Stretch mode `canvas_items` + aspect `expand`.** The game is designed at 1280×720. When
  the window is resized, everything scales smoothly, and a wider window shows more of the
  sea instead of black bars.
- **Default gravity = 0.** Gravity pulls physics bodies "down" the screen. In a top-down
  game, down is south, not the floor, so gravity is off.
- **The `.godot/` folder** is Godot's cache (imported textures, editor layout). It is
  rebuilt automatically, so it is ignored by git. The `.import` files next to assets
  (import settings) and the `.uid` files next to scripts (stable IDs, so references
  survive renames and moves) are **not** caches, so they are committed.

### Key files

- `project.godot`: all project settings, the Input Map and layer names
- `scenes/world/main.tscn`: the main scene (placeholder for now)
- `.gitignore`: what git ignores, and why

### Before moving on, make sure you understand

- What `res://` means.
- What a node is and what a scene is, and that the main scene is what F5 runs.
- Why code uses action names (`sail_up`) and not keys (`W`).
- The difference between a collision **layer** and a collision **mask**.
