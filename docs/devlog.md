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

---

## Step 1: Old Barnacle and momentum sailing (2026-12-21)

### What was built

- **`ShipMotor`**, a reusable component with the sailing physics. Speed eases toward a target
  set by the sails, turning builds up and dies down gradually, and sideways drift after a turn
  fades out. The crab ships in step 6 will reuse it.
- **Old Barnacle** (`scenes/player/old_barnacle.tscn`): a `CharacterBody2D` with three children:
  - `Visuals` (the drawing)
  - `HullShape` (its collision capsule)
  - `ShipMotor` (the physics)
- **Sail levels:** W/S step between Furled, Half and Full sail (`sail_throttles` = 0, 0.5, 1).
  A/D steer.
- **Placeholder art drawn in code:** a sleepy-eyed sea turtle that blinks, with paddling
  flippers, a wagging tail, a wooden deck, 3 cannons per side, a mast and a sail that
  billows open, and Captain Snap in a tricorn at the wheel.
- **`Palette`** (`scripts/palette.gd`): shared colors, so all placeholder art matches.

Default tuning, measured in a test run (retuned after the first playtest to feel more
responsive): 0 → top speed (250 px/s) in about 2.5 s. A hard 180° turn at full sail takes
about 2.7 s with a turn radius of about 170 px. Letting go of the helm, the ship keeps turning
for 0.4 s. Furling the sails, it glides about 380 px before stopping.

**Tuning lesson from the playtest:** a value you change in the Inspector is saved in the
`.tscn` and *overrides* the script's default for that scene. To change the default for every
ship, change the number in the script. To change just one scene or instance, use the
Inspector. The ↺ (revert) icon next to a property removes the override.

### Concepts

- **The three main 2D physics nodes.**
  - `CharacterBody2D`: *you* decide its velocity in code, then `move_and_slide()` moves it and
    handles collisions. Best when you want full control over how something moves, like our
    boat physics.
  - `RigidBody2D`: the *physics engine* moves it with forces and impulses. Realistic, but hard
    to make feel exactly the way you want.
  - `Area2D`: doesn't move by itself or collide. It only reports overlaps ("something entered
    me"). Cannonballs and hurtboxes will be areas.

  Old Barnacle uses **motion mode Floating**: there's no floor or gravity at sea, so every
  collision is just a wall.
- **`_physics_process(delta)` vs `_process(delta)`.**
  - `_physics_process` runs at a fixed 60 times per second, the same on every computer. Use it
    for movement and gameplay.
  - `_process` runs once per drawn frame, which varies with the monitor. Use it for visuals
    only (here, passing the speed to the flipper animation).
  - `delta` is the time since the last call, in seconds. Multiplying by it makes "units per
    second" correct at any frame rate.
- **Scenes inside scenes.** `main.tscn` contains an *instance* of `old_barnacle.tscn`.
  Changing the ship scene changes every instance of it. Values set on the instance in Main
  (position, rotation) only affect that one copy.
- **`class_name`** registers a script as a new type (`ShipMotor`, `OldBarnacle`). You can use
  it in type hints, and it appears in the editor's "Add Node" list.
- **`@export`** puts a variable in the Inspector.
  - `@export_range(min, max, step, hints)` adds a slider. The `"suffix:px/s"` hint shows units,
    and `"radians_as_degrees"` lets you edit an angle in degrees while the code uses radians.
  - `@export_group` groups variables under a heading.
  - `##` comments above a variable become its Inspector tooltip.
- **`@onready var x = $Child`** looks up a child node right before `_ready()` runs. `$Name` is
  shorthand for `get_node("Name")`.
- **Signals.** `signal sail_level_changed(level, level_count)` declares an announcement, and
  `sail_level_changed.emit(...)` sends it. The ship doesn't know or care who listens. The HUD
  will listen to this one in step 7.
- **Two ways to read input:**
  - `_unhandled_input(event)` is called once per input *event*. That's ideal for one-off
    presses like raising the sails, and menus can catch the event first.
  - `Input.get_axis(&"steer_left", &"steer_right")` *checks the current state* every frame,
    which is right for held controls. It returns -1 to 1, and gamepad sticks give the values
    in between.
- **Drawing with code.**
  - `_draw()` paints shapes (`draw_circle`, `draw_colored_polygon`, `draw_polyline`, ...).
    Godot only calls it after `queue_redraw()`, so the visuals call that every frame to animate.
  - `@tool` makes the script run inside the editor too, which is why you can see the turtle in
    the 2D view. `Engine.is_editor_hint()` lets the script behave differently there; here, it
    doesn't animate in the editor.
- **Local directions.** Rotation 0 faces right (+X). `Vector2.from_angle(rotation)` is the
  ship's "forward" arrow. `velocity.dot(forward)` measures how much of the motion goes that
  way, and the rest is sideways drift. A ship's left side is local −Y, its right side +Y.
- **Easing values.**
  - `move_toward(a, b, step)` moves `a` toward `b` by at most `step`. That's how speed and turn
    rate build up gradually: that's momentum.
  - `x *= exp(-k * delta)` shrinks `x` by the same share every second, whatever the frame rate.
    The keel uses it to fade out drift.

### Key files

- `scripts/components/ship_motor.gd`: the sailing physics (pure math, no input, no drawing)
- `scenes/player/old_barnacle.gd`: input → sail level and steering → motor → `move_and_slide()`
- `scenes/player/old_barnacle_visuals.gd`: all of the art, plus `set_sail_level()` and
  `speed_ratio`
- `scenes/player/old_barnacle.tscn`: the node tree that combines them

### Before moving on, make sure you understand

- Why the ship is a `CharacterBody2D` and not a `RigidBody2D`.
- Why movement goes in `_physics_process` and why we multiply by `delta`.
- How the ship (parent) *calls down* into `ShipMotor` and `Visuals`, while announcing changes
  upward with a signal.
- What `move_toward` does, and how it creates momentum.
