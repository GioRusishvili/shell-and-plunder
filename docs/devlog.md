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

---

## Step 2: Camera follow and the ocean (2026-12-21)

### What was built

- **`GameCamera`** (`scenes/world/game_camera.tscn`): a `Camera2D` that eases after Old
  Barnacle and looks ahead in the direction you sail. At full sail, the ship sits about
  120 px behind the center of the screen, so you see what's coming. It is zoomed out a little
  (0.85) to show more sea. If its target disappears (sinking, in step 8), it stays where it is.
- **The ocean** (`scenes/world/ocean.tscn` + `ocean.gdshader`): a huge rectangle colored by
  a **shader**. Soft light and dark patches drift slowly, and little "~" wave marks bob and
  fade. The pattern is fixed in the world, so you can see yourself move past it.
- **Physics interpolation** is turned on, so motion stays smooth on monitors faster than 60 Hz.
- Sailing was retuned after your first playtest (see the step 1 numbers).

### Concepts

- **`Camera2D`** decides which part of the world the screen shows. Only one camera is active
  at a time. `zoom` below 1 shows more of the world, above 1 shows less. The camera is its own
  scene, not a child of the ship. As a child, it would spin whenever the ship turns, and it
  would vanish when the ship sinks.
- **Exported node references.** `@export var target: Node2D` lets you pick the node to follow
  in the Inspector. The main scene connects the camera to the ship, and the camera never
  searches the tree. This keeps the camera reusable: point it at a different node and it
  follows that one.
- **Processing order.** Nodes with a higher `process_physics_priority` run later in each
  physics frame. The camera uses 100, so it moves *after* the ships.
- **Frame-rate-independent smoothing.** `position.lerp(goal, 1.0 - exp(-speed * delta))`
  closes the same share of the gap every second, whatever the frame rate: quick when far,
  gentle when close.
- **Physics interpolation.** Physics runs 60 times a second, but a 144 Hz monitor draws 144
  frames a second. Without help, moving things only update on physics frames and look
  jittery. With interpolation on, Godot draws each object *between* its last two physics
  positions, so motion looks smooth. The rules:
  - Move nodes only in `_physics_process`.
  - Keep purely visual wobble inside `_draw()`. That's why the turtle's breathing bob moved
    there.
  - After a jump (teleport or spawn), call `reset_physics_interpolation()`.
  - `Camera2D` needs Process Callback set to Physics. Godot printed a warning until this was
    set, and a test confirmed that the camera then blends between physics frames by itself.
- **Shaders.** A shader is a tiny program that runs on the graphics card for every pixel at
  once, which makes it perfect for an endless, animated sea.
  - `vertex()` runs once per corner of the shape; `fragment()` runs once per pixel and sets
    its `COLOR`.
  - A **`varying`** passes values from `vertex()` to `fragment()`. Here it carries each
    pixel's world position.
  - A **`uniform`** is a setting you can change in the Inspector under the material's Shader
    Parameters.
  - `TIME` counts seconds, for animation.
  - A shader is attached to a node through a **`ShaderMaterial`**.
- **A shader gotcha** (a bug found and fixed in this step): `fwidth()` compares a pixel with its
  neighbors. Inside an `if` that neighboring pixels disagree on, it returns garbage, which
  drew thin lines along the wave grid. Compute it before any `if`.
- **Draw order.** Nodes draw in tree order, top to bottom, unless `z_index` says otherwise.
  The ocean uses `z_index = -100`, so it's always the bottom layer.
- **`is_instance_valid(node)`** checks whether a node still exists before you use it. Freed
  nodes crash the game if you touch them.

### Key files

- `scenes/world/game_camera.gd`: follow, look-ahead, `snap_to_target()`
- `scenes/world/ocean.gdshader`: the sea pattern
- `scenes/world/main.tscn`: Ocean, then OldBarnacle, then GameCamera (with `target` set)
- `project.godot`: `physics/common/physics_interpolation = true`

### Before moving on, make sure you understand

- Why the camera is a separate scene rather than a child of the ship.
- What physics interpolation fixes, and the one rule it imposes: move things only in
  `_physics_process`.
- What `vertex()`, `fragment()`, a `uniform` and a `varying` are in a shader.

---

## Step 3: Wind and the HUD wind indicator (2026-12-21)

### What was built

- **`Wind`** (`scenes/world/wind.tscn`): a direction and a strength (0 to 1). Every 8–16
  seconds it picks a new direction (up to 70° away) and strength, then eases toward them over
  several seconds.
- **Wind in `ShipMotor`**: a new `wind` input next to `throttle` and `steer`.
  - Sails are up to 30% faster with full wind straight behind and 30% slower sailing straight
    into it.
  - The wind also carries the ship gently downwind (up to 18 px/s), even with the sails
    furled.
  - Measured at full sail and full wind: 343 px/s downwind, 157 px/s upwind.
- **A red pennant** on Old Barnacle's mast streams downwind and flutters faster in strong wind.
- **The HUD** (`scenes/ui/hud.tscn`): a `CanvasLayer` with a reusable **`WindIndicator`**, a
  compass badge in the top-right corner.
  - The arrow points where the wind blows, and gust lines behind it count the strength.
  - The label names the strength: Light breeze, Fresh breeze, Strong wind, Gale!

### Concepts

- **Where the wind lives.** The wind is a node in the main scene, not an autoload (a global
  singleton). It belongs to the *sea*: the on-foot island raids won't have wind, and a future
  level could have a different wind. The ship and the HUD each get it through an exported
  property, `@export var wind: Wind`, which `main.tscn` fills in.
- **Signals vs. reading values.** Use a signal for an *event*, something that happens once
  (`sail_level_changed`, and later `died`). Wind changes a little every frame, so a signal
  would fire 60 times a second and say nothing new. The ship and the HUD just *read* it each
  frame instead.
- **The dot product as "how much is this lined up".** `wind.dot(forward)` is +strength with
  the wind straight behind, 0 from the side and −strength straight ahead. One line turns that
  into "faster with it, slower against it".
- **Local space.** The pennant is drawn in the ship's own coordinates, so the world-space wind
  is turned into ship space with `.rotated(-rotation)`. If the ship faces east and the wind
  blows toward the east (from behind the ship), the flag streams forward, along the ship's +X.
- **`lerp_angle`** eases between angles the short way round the circle. Easing from 350° to
  10° goes through 0°, not backwards through 180°.
- **`CanvasLayer`**: a separate drawing layer that ignores the camera. Anything under it
  stays fixed on the screen. That's what makes a HUD.
- **`Control` nodes and anchors.** UI nodes (`Control`, `Label`, ...) position themselves with
  **anchors**: points relative to the parent's edges, 0 = left/top and 1 = right/bottom.
  The wind badge is anchored to the top-right corner, so it stays there at any window size.
  The **offsets** say how far from the anchors its edges sit.
- **Instancing a UI widget.** `WindIndicator` is its own scene, so other screens can reuse it.
  The HUD *calls down* into it with `show_wind()`.

### Key files

- `scenes/world/wind.gd`: how the wind wanders (`_pick_new_target()`, easing in
  `_physics_process`)
- `scripts/components/ship_motor.gd`: the "Wind" group and the `drift` / `wind_factor` lines
  in `next_velocity()`
- `scenes/player/old_barnacle_visuals.gd`: `_draw_pennant()`
- `scenes/ui/wind_indicator.gd`: the badge drawing and the strength names

### Before moving on, make sure you understand

- Why the wind is read each frame instead of sent with a signal.
- Why the wind is a node in the main scene and not an autoload.
- What `a.dot(b)` tells you when both are directions.
- What a `CanvasLayer` does, and what anchors do for a `Control`.

---

## Step 4: Broadsides, cannonballs and cooldowns (2026-12-21)

### What was built

- **`CannonBattery`** (`scripts/components/cannon_battery.gd`): a reusable component for one
  side's row of cannons.
  - `fire()` sets off a rolling volley, three cannons a few hundredths of a second apart in
    random order, then reloads for 2.2 seconds.
  - It reports with the signals `fired` and `reloaded`, and offers `get_reload_progress()`
    for the HUD later.
  - Which layer its cannonballs are on and what they hit are exported, so the crab ships
    (step 6) can use the same component and aim at the player instead.
- **Old Barnacle** has a `LeftBattery` and a `RightBattery`. **Q** fires the left side and
  **E** the right; hold a button and that side fires each time it has reloaded.
  - Each broadside kicks the ship gently sideways, away from the shot.
  - While a side reloads, its barrels are pulled in, and they roll back out when it's ready.
- **`Cannonball`** (`scenes/projectiles/cannonball.tscn`): an `Area2D` that flies straight
  for 0.75 s (about 420 px), then drops into the sea with a splash and frees itself.
  - It is drawn rising and falling in an arc over its shadow, which fakes height in a flat
    top-down game.
  - It keeps 60% of the ship's own speed, so shots fired while sailing fast don't trail
    behind.
- **Effects** (`scenes/effects/`): `MuzzleSmoke` (a flash and puffs of smoke) and `Splash`
  (a foam ring and hopping droplets). Each one plays once, then frees itself.
- The main scene gained a **`Projectiles`** node, a container that all cannonballs and
  effects are added to.

### Concepts

- **`PackedScene` and `instantiate()`**: spawning at runtime.
  - A `.tscn` file loaded into an `@export var projectile_scene: PackedScene` is a blueprint.
  - `instantiate()` builds a fresh copy of the whole scene, and `add_child()` puts it in the
    game.
  - That's how every cannonball, puff of smoke and splash is made.
- **`queue_free()`**: removes a node and its children at the end of the frame. Anything you
  spawn must eventually free itself, or the game slowly fills up with invisible leftovers.
  The test checked that `Projectiles` is empty again after the shots finished.
- **Why a container, not the ship**: a child moves with its parent. If cannonballs were
  children of Old Barnacle, they would turn and slide with the ship after being fired. They
  go into `Main/Projectiles`, which the main scene hands to the ship (call down) like `wind`.
- **`Area2D`**: a physics shape that only *detects* overlaps and never pushes anything.
  - `monitoring`: does it look for others? The cannonball does.
  - `monitorable`: can others detect it? Nobody needs to detect a cannonball, so that's off.
  - Step 5 makes the cannonball do something when it overlaps an enemy's hurtbox.
- **Collision layers in code**: `@export_flags_2d_physics` shows a checkbox grid of the
  named layers in the Inspector. The player's batteries put cannonballs on layer 3
  (`player_projectile`) and mask 2 (`enemy`).
- **A node's transform as directions**: `global_transform.x` is the node's own +X axis in
  world space. Each battery is rotated ±90° so that its +X points out of one side of the
  ship: that is the firing direction. `global_transform * point` turns a point from the
  node's own space into world space (where the muzzle is).
- **Signals with extra arguments: `bind()`**. Both batteries emit `fired(direction)`, and
  the ship connects both to *one* handler: `fired.connect(_on_broadside_fired.bind(-1))`.
  `bind(-1)` tacks a `side` argument onto every call, so the handler knows which side fired.
- **A cooldown as a number**: `_reload_time_left` counts down in `_physics_process`, and the
  battery is ready at 0. A `Timer` node would also work, but a float is easier to read for
  the reload bar and to pause.
- **Faking height**: `4·t·(1 − t)` is 0 at the start and end of the flight and 1 in the
  middle. The visuals lift the ball by that much over its shadow and shrink the shadow,
  while the actual flight (and hit detection) stays flat.

### Key files

- `scripts/components/cannon_battery.gd`: `fire()`, `_shoot_cannon()`, `_place()`
- `scenes/projectiles/cannonball.gd`: flight in `_physics_process`, landing in
  `_land_in_water()`
- `scenes/player/old_barnacle.gd`: `_ready()` (handing over the container, connecting
  `fired`), and firing in `_physics_process`
- `scenes/effects/splash.gd`, `scenes/effects/muzzle_smoke.gd`: small one-shot effects drawn
  with `_draw()`

### Before moving on, make sure you understand

- The difference between a `PackedScene` (the blueprint) and an instance (one built copy).
- Why cannonballs are added to `Projectiles` instead of to the ship.
- What `bind()` adds to a signal connection.
- Why a cannonball sets `monitorable = false`, and what step 5 will need `monitoring` for.

---

## Step 5: Health, hits and hit feedback (2026-12-21)

### What was built

- **`Health`** (`scripts/components/health.gd`): hit points.
  - `take_damage()`, `restore()`, `is_dead()` and `get_ratio()`.
  - Signals: `damaged`, `health_changed` and `died`, which fires exactly once.
- **`Hurtbox`** (`scripts/components/hurtbox.gd`): the `Area2D` that cannonballs find.
  - When struck, it emits `hit(damage, direction)` and leaves it to its owner to decide
    what a hit does.
- **Cannonballs now hit**: on overlapping a `Hurtbox` they call `take_hit()`, play a
  **`HitBurst`** (a gold flash, a ring of spray and splinters flying on along the shot) and
  remove themselves.
- **`HitFlash`** (`scripts/components/hit_flash.gd` + `hit_flash.gdshader`): flashes a
  node's drawing white for 0.2 s.
- **Camera shake**: `GameCamera.add_trauma()`. Hits add "trauma", which fades away; the
  shake grows with trauma *squared*.
- **Old Barnacle** has a `Hurtbox`, a `Health` (100) and a `HitFlash`.
  - When hit, it flashes, gets knocked along the shot's path and the sleepy turtle goes
    wide-eyed.
  - It passes `damaged` and `died` on up. (What happens at 0 health is step 8's game over.)
- **Target barrels** (`scenes/world/target_barrel.tscn`): three floating practice targets
  with a bullseye and a cheeky face, built from the same components.
  - They have 40 health (4 hits), flinch and crack when hit, burst apart when broken and
    pop back up after 5 seconds.
- **`main.gd`**: the main scene's first script. It connects Old Barnacle's `damaged` and the
  barrels' `destroyed` to camera shake.
- The resave tool registers the uids it hands out, so a new scene and the scenes using it can
  be resaved in one run.

### Concepts

- **Hitbox and hurtbox.** The thing that *deals* damage (the cannonball's shape) looks for the
  thing that *can take* damage (a `Hurtbox`). They are separate from the ship's body, which
  is only for bumping into things. That lets a hurtbox be a different size from the hull,
  and a broken barrel can stop being hittable without changing anything else.
- **Damage goes through components, not inheritance.** No "Damageable" base class: anything
  that has a `Hurtbox` and a `Health` can be hit, whether it's a ship, a barrel or later a
  kraken tentacle.
  - Each owner wires the two together in its `_ready()` and adds its own reaction (flash,
    flinch, knockback).
- **Passing a signal up**: `_health.damaged.connect(damaged.emit)` connects one signal
  straight to another signal's `emit`. When `Health` reports damage, the ship reports the
  same thing upward, so `main.gd` only needs to know about the ship, not its insides.
- **A scene's own script wires its children** (`main.gd`). Children don't know about each
  other: the ship doesn't know the camera exists. The parent listens to their signals and
  calls down into the others. That's "call down, signal up" across a whole scene.
- **When exported values arrive**: a `var x = max_health` line runs *before* the Inspector's
  values are applied, so it would still see the default. That's why `Health` fills in
  `current_health` in `_ready()`.
- **Deferred changes during physics**: hits are reported from inside the physics step, where
  physics settings (`monitorable`, a shape's `disabled`) can't change. `set_deferred()`
  applies the change at the end of the frame instead.
- **`tree_exiting`**: every node emits it when it leaves the scene tree. The cannonball
  connects its effect's `tree_exiting` to its own `queue_free`: when the effect is done, the
  ball goes too.
- **A material of its own**: every `HitFlash` creates a new `ShaderMaterial` for its target.
  If entities shared one material, flashing one would flash them all.
- **Trauma-based shake**: hits *add* trauma (0 to 1), which drains away over time. The camera
  `offset` wobbles by noise × trauma². `FastNoiseLite` gives smooth randomness, so the shake
  rolls instead of jittering.
  - `offset` shifts the view without moving the camera node, so it doesn't disturb following.
- **Inner classes**: `HitBurst` declares `class Splinter` inside its script, a tiny bundle of
  values used only there.

### Key files

- `scripts/components/health.gd`, `scripts/components/hurtbox.gd`: the damage components
- `scenes/projectiles/cannonball.gd`: `_on_area_entered()`, `_stop_with()`
- `scenes/player/old_barnacle.gd`: `_ready()` wiring and `_on_hurtbox_hit()`
- `scenes/world/target_barrel.gd`: the same components used again, plus breaking and respawning
- `scenes/world/game_camera.gd`: `add_trauma()`, `_update_shake()`
- `scenes/world/main.gd`: wiring events to the camera

### Before moving on, make sure you understand

- Why the hurtbox is a separate node from the ship's body.
- The path a hit takes: cannonball → `Hurtbox.take_hit()` → `hit` → owner → `Health` →
  `damaged` → ship's `damaged` → `main.gd` → camera.
- Why `main.gd` connects the shake instead of the ship calling the camera itself.
- Why `set_deferred()` is needed when turning off a hurtbox in the middle of a hit.

---

## Step 6: The crab navy (2026-12-21)

### What was built

- **`BroadsideAI`** (`scripts/components/broadside_ai.gd`): an enemy captain's brain, and
  a small state machine.
  - **APPROACH**: far away, sail straight at the target.
  - **CIRCLE**: within 600 px, circle the target at about 300 px (inside cannon range),
    turned side-on.
  - Fires the broadside facing the target once it has stayed lined up for 0.3 s, aiming
    partly ahead of a moving target (`lead_accuracy` 0.6).
- **`CrabShip`** (`scenes/enemies/crab_ship.tscn`): a big orange crab with a gun deck and a
  navy sail on its back.
  - It is built from the same components as Old Barnacle: `ShipMotor`, two
    `CannonBattery`s, `Hurtbox`, `Health` and `HitFlash`.
  - Stats: slower (175 px/s), 50 health, two small cannons a side (6 damage each,
    3.6 s reload).
  - When sunk it bursts, gets dizzy spiral eyes, spins, shrinks and fades under foam rings.
- **Spawning** in `main.gd`: one crab at a time appears 1,100 px away (out of sight) and
  sails in. After each sinking, the next one comes 3 s later, and the **ships sunk** counter
  (top-left of the HUD) goes up.
- New palette colors for the crab navy.

### Concepts

- **A state machine**: an `enum` lists the states, a `state` variable holds the current one,
  and `match state:` runs that state's behavior. Each state is simple on its own, and the
  rules for switching are in one place.
- **Hysteresis**: the crab starts circling below 600 px but only goes back to approaching
  above 780 px. With a single threshold, a target sitting right at the edge would make it
  flicker between states every frame.
- **Same motor, different driver**: the AI writes `throttle` and `steer` exactly as the
  keyboard does for Old Barnacle, so crabs obey the same physics, momentum and wind as the
  player.
- **Steering toward a heading**: `angle_difference(heading, desired)` gives the signed
  shortest turn. The helm goes hard over when 25° or more off, and proportionally less when
  closer.
  - Anticipation eases off early, because turning inertia keeps a turn going for a moment.
  - The first version circled 60 px too wide. Holding a turn needs a little steering error,
    so a purely proportional controller always settles a bit off its target (steady-state
    error). A stronger pull back to the circle fixed it.
- **Leading a target**: aim at where the target will be when the ball arrives, using its
  velocity × flight time. Scaling the lead below 1 makes crabs beatable by changing course.
- **Configuring before `add_child()`**: `main.gd` sets a new crab's `target`, `wind` and
  `projectile_parent` *before* adding it, so they're ready when its `_ready()` runs. It's the
  same injection the Inspector does for nodes placed in the editor.
- **`get_tree().create_timer()`**: a one-off timer without a `Timer` node. Connect its
  `timeout` to a function.
  - The second argument, `false`, makes it pause when the game is paused (step 8).
  - The third, `true`, makes it fire during a physics frame, where spawning belongs.
- **Balancing through exports**: the first version sank a passive player in 24 s and hit
  every shot. Reload time, damage, spread and `lead_accuracy` are all Inspector values, so
  the balance can be tuned without code.

### Key files

- `scripts/components/broadside_ai.gd`: `think()`, `_aim()`, `_steer_toward()`
- `scenes/enemies/crab_ship.gd`: how the AI's answers drive the motor and batteries; sinking
- `scenes/enemies/crab_ship_visuals.gd`: the crab's drawing and expressions
- `scenes/world/main.gd`: `_spawn_crab()`, `_on_crab_sunk()`

### Before moving on, make sure you understand

- The two states, and what switches between them.
- Why the AI fills in `throttle`/`steer` instead of moving the crab itself.
- What hysteresis prevents.
- Why `target`, `wind` and `projectile_parent` are set before `add_child()`.

---

## Step 7: The HUD: health and broadside reloads (2026-12-22)

### What was built

- **`HealthBar`** (`scenes/ui/health_bar.tscn`): a reusable widget in the top-left corner.
  - A shell badge, a rounded bar and "70 / 100" on it.
  - The bar is green above half health, gold below, and red and pulsing below 30%.
  - On a hit it drops at once, but a pale **chip** shows the part just lost and drains
    away after half a second. The bar flashes and shakes.
- **`ReloadGauge`** (`scenes/ui/reload_gauge.tscn`): one per broadside, bottom-centre.
  - A badge with a cannon pointing to its side, and a blue ring filling up while the crew
    reloads.
  - It turns gold and pops when loaded, with the key that fires it (Q / E) on a keycap
    underneath.
- Old Barnacle passes `health_changed` on up and offers `get_health()`, `get_max_health()`
  and `get_reload_progress(side)` for displays.
- "Ships sunk" moved under the health bar.

### Concepts

- **Two ways to feed a HUD**, following the events-vs-state rule:
  - Health changes now and then, so `main.gd` connects the ship's `health_changed` to the
    HUD's `show_health()`.
  - Reloads change every frame, so the HUD reads them from the ship each frame through its
    exported `player` reference, like the wind.
- **A signal straight into a method**: `_barnacle.health_changed.connect(_hud.show_health)`
  needs no handler in between, because the signal's arguments `(current, maximum)` match
  the method's parameters.
- **Signals only report changes**: nothing is emitted at the start, so `main.gd` shows the
  starting health once itself, with `get_health()`.
- **`StyleBoxFlat`**: Godot's description of a box, with a fill color, rounded corners and
  borders. It's what buttons and panels are drawn with.
  - `draw_style_box()` draws one inside `_draw()`, which is how the health bar gets its
    rounded ends.
  - A `Label`'s `theme_override_styles/normal` puts one behind the text, which is how the
    Q/E keycaps are made.
- **Containers**: an `HBoxContainer` lays its children out in a row, with
  `theme_override_constants/separation` between them.
  - Children of a container don't place themselves (`layout_mode = 2`).
  - Its `alignment` centres the gauges in the bottom-centre anchored box.
- **Reading the Input Map at runtime**: `InputMap.action_get_events(&"fire_left")` lists the
  inputs bound to an action. The gauge shows the first key's name, so the HUD stays right if
  the controls are ever rebound.
- **The "delayed chip" health bar**: two values, the real health and a trailing one that
  waits, then catches up. That's a common game-UI trick for making the size of a hit
  readable.

### Key files

- `scenes/ui/health_bar.gd`: `show_health()`, the chip in `_process()`, `_fill_color()`
- `scenes/ui/reload_gauge.gd`: `show_reload()`, the ring in `_draw()`, `_key_name()`
- `scenes/ui/hud.gd`: what is pushed in, and what is read every frame
- `scenes/world/main.gd`: connecting `health_changed` to the HUD

### Before moving on, make sure you understand

- Why health is pushed to the HUD but reloads are read by it.
- Why `main.gd` calls `show_health()` once at the start.
- What a container does for its children, and what anchors do for the container.

---

## Step 8: Game over, restart and pause (2026-12-22)

### What was built

- **Sinking**: at 0 health Old Barnacle stops answering the controls, lowers its sails and
  coasts.
  - It bursts into splinters and spins under, with dizzy spiral eyes, under foam rings.
  - The crabs lose their target and idle, and no new crabs come.
- **`GameOverScreen`** (`scenes/ui/game_over_screen.tscn`): "Shipwrecked!" fades in 1.8 s
  after the sinking, with **ships sunk** and **time afloat**. **R** sets sail again.
- **`PauseMenu`** (`scenes/ui/pause_menu.tscn`): **Esc** pauses the whole game and shows the
  controls. Esc resumes, **R** restarts. As decided in step 0, R does nothing during play.
- **`ui_theme.tres`**: one `Theme` for the screens and the reload gauges' keycaps: a cream
  panel with a wooden border, ink text, and `Title` and `KeyCap` label styles.
- **`InputHints`** (`scripts/input_hints.gd`): static helpers that name the keys bound to
  an action. The gauges, the pause menu's controls table and every "press R" hint use it.
- `main.gd` runs the game: it counts time afloat, pauses, restarts and shows game over.
- The project version is now **0.1.0**, and the README describes how to play.

### Concepts

- **Pausing**: `get_tree().paused = true` stops `_process`, `_physics_process` and input on
  every node whose **Process Mode** is Pausable or Inherit (the default).
  - The pause menu is set to **Always**, so it keeps hearing keys while everything else is
    frozen.
  - `main.gd` can open the menu but can't close it: once paused, it hears nothing. So the
    menu reports `resume_requested`, and `main.gd` unpauses. A paused node's methods still
    run when *called*; only its callbacks stop.
- **Restarting**: `get_tree().reload_current_scene()` throws the main scene away and loads
  a fresh copy, so every node starts from scratch.
  - The paused flag belongs to the tree, not the scene, and would survive the reload. That's
    why `_restart()` unpauses first.
- **Input order and `set_input_as_handled()`**: `_unhandled_input` reaches deeper and later
  nodes first, so the pause menu sees Esc before `main.gd`.
  - While closed, the menu ignores Esc and `main.gd` opens it.
  - While open, the menu takes the key and marks it handled, so nothing else reacts to the
    same press.
- **Timers and pause**: `create_timer(delay, false)` doesn't run while paused, so a respawn
  or game over can't sneak in behind the pause menu. Time afloat is counted in
  `_physics_process`, so it stops too.
- **Themes**: a `Theme` resource holds default styles for every kind of `Control` beneath
  the node it is set on, such as label colors and panel boxes.
  - A **type variation** (`Title`, `KeyCap`) is a named variant of a type. A `Label` picks one
    with `theme_type_variation`.
  - One file styles every screen, instead of overrides on each node.
- **Unique names (`%Stats`)**: mark a node "Access as Unique Name" and a script finds it
  with `%Name`, wherever it sits in the scene, so rearranging the layout doesn't break
  `$Long/Path/To/It`.
- **Building nodes in code**: the pause menu creates its controls table with `Label.new()`,
  sets it up and calls `add_child()`. That's the same tree you build in the editor.
- **`Tween`**: `create_tween().tween_property(node, ^"modulate:a", 1.0, 0.6)` animates a
  property to a value over time. It's what fades the game-over screen in.
- **Static helpers**: `InputHints` only has `static func`s. They're called on the class
  (`InputHints.key_name(&"pause")`), with no node or instance needed.

### Key files

- `scenes/world/main.gd`: `_unhandled_input()`, `_resume()`, `_restart()`, `_on_player_died()`
- `scenes/ui/pause_menu.gd`, `scenes/ui/game_over_screen.gd`: the screens
- `scenes/player/old_barnacle.gd`: `_on_died()`, `_sink()`
- `scenes/ui/ui_theme.tres`, `scripts/input_hints.gd`: shared UI pieces

### Before moving on, make sure you understand

- Why the pause menu, not `main.gd`, handles the Esc that *closes* it.
- Why `_restart()` unpauses before reloading.
- What Process Mode Always does, and why only the pause menu has it.
- What a Theme gives you over per-node overrides.

---

## v0.1 complete

Eight steps built a small, complete game loop:

- momentum sailing in a shifting wind,
- broadsides with reloads,
- health, hits and feedback,
- an enemy with a state-machine AI,
- a HUD,
- game over, restart and pause.

Along the way:

- Nearly everything is built from **components** (`ShipMotor`, `CannonBattery`, `Hurtbox`,
  `Health`, `HitFlash`, `BroadsideAI`). The crab ship is Old Barnacle's parts with an AI at
  the helm.
- Communication follows **call down, signal up**, with `main.gd` wiring the scene together.
- Every tunable number is an **export**, so balance happens in the Inspector.

---

## Step 9: Crab ships that bite (2026-12-22)

### What was built

The v0.1 playtest verdict was "the crab wasn't really a threat". A simulation of many fights
showed why: crabs rarely got to shoot at a moving ship at all. Two things changed.

- **`BroadsideAI` has a third state, ATTACK.** When the broadside facing you is loaded and you
  are in range, the crab turns exactly side-on to you and fires, then goes back to CIRCLE while
  it reloads. The ship tells the brain what is loaded through `left_loaded` / `right_loaded`.
- **It cuts you off.** While approaching, it heads for where you will be in `intercept_time`
  (1.5 s) instead of trailing behind you.
- **New tuning:**

| Value | Before | Now |
|---|---|---|
| Crab top speed (Old Barnacle: 250) | 175 px/s | 220 px/s |
| Crab acceleration | 70 px/s² | 95 px/s² |
| `fire_arc` | 12° | 18° |
| `aim_time` | 0.3 s | 0.2 s |

Damage, health and reload time are unchanged. Simulated results against one crab:

| Player | Damage per second, before | Now |
|---|---|---|
| Sitting still | 2.9 | 3.0 |
| Turning in circles | 0.9 | 2.0 |
| Fighting back | 0.2 | 1.5 |

Sailing away in a straight line still works: you are a little faster than a crab.

### Concepts

- **Find the cause before turning up the numbers.** The obvious fix was more damage or more
  speed. Making the *old* brain faster made it hit a fighting player even less. The flaw was in
  the steering: it only fired within 12° of side-on, but steered away from side-on whenever it
  was more than about 20 px off its ideal circle.
- **Two goals that fight each other need two states.** "Keep my distance" and "point my guns"
  want different headings. One state trying to do both did neither well. CIRCLE now handles
  the distance and ATTACK handles the guns.
- **Intercepting**: `to_target + target_velocity * intercept_time` points at a future position.
  It is the same idea as leading a shot, used for steering.
- **Measuring balance**: running the real game without graphics, much faster than real time,
  with scripted players, turns "feels weak" into numbers you can compare. It can't tell you
  whether a fight is fun; only playing can.
- **Script default or scene override?** The firing values changed in `broadside_ai.gd` (the
  default for anyone using that brain). The speed changed in `crab_ship.tscn`, because
  `ShipMotor` is shared and its default belongs to Old Barnacle.

### Key files

- `scripts/components/broadside_ai.gd`: `think()`, `_update_state()`, `_aim_point()`
- `scenes/enemies/crab_ship.gd`: handing over `left_loaded` / `right_loaded`
- `scenes/enemies/crab_ship.tscn`: the ShipMotor's speed and acceleration

### Before moving on, make sure you understand

- The three states, and what makes the crab enter and leave ATTACK.
- Why a faster crab with the old brain was not more dangerous.
- Why one value was changed in a script and another in a scene.

---

## Step 10: Enemy waves (2026-12-22)

### What was built

- **`WaveSpawner`** (`scenes/world/wave_spawner.gd`), a node in the main scene that took
  spawning out of `main.gd`.
  - Wave 1 has 1 crab, and every wave adds one. At most 4 are afloat at once; the rest sail
    in as others sink.
  - From wave 5 on, crabs get +10% health and −5% reload time per wave.
  - 3 s of calm at the start and 6 s between waves.
- **Repairs**: clearing a wave gives Old Barnacle 15 health back (`repair_per_wave` on Main).
- **HUD**: "Wave 3" or "Next wave in 4" at the top, and a **`WaveBanner`** that announces each
  wave and each victory.
- **Crabs keep apart**: each has a **`Lookout`** area that sees nearby crabs and barrels, and
  the AI bends its course away from them. With four crabs around a ship that sat still, the
  time any two spent touching fell from 17% to 3%.
- **Crabs lose patience**: after 4 s of circling with loaded guns and no shot, a crab turns
  round and circles the other way.

In simulated runs, an Old Barnacle without upgrades sank in waves 3 to 5, after 1 to 3
minutes.

### Concepts

- **A state machine again, for the game's rhythm.** `BroadsideAI` uses one for a captain's
  decisions; `WaveSpawner` uses one (BREAK, FIGHT, STOPPED) for the flow of a run.
- **One node, one job.** `main.gd` was collecting jobs. Now `WaveSpawner` decides *when crabs
  come* and only reports it; `main.gd` decides *what that means*: repair, banner, camera
  shake. Neither needs to know how the other works.
- **Counting instead of searching.** The spawner keeps two numbers, crabs still to come and
  crabs afloat. The wave is over when both are 0. It doesn't count the children of `Enemies`,
  because a sinking crab stays there until its animation ends.
- **An `Area2D` as a sensor.** `get_overlapping_bodies()` lists what is inside right now.
  The Lookout is on no layer (nothing can detect it) and masks `enemy`, so it finds crabs and
  barrels without any list of ships. Sunk crabs turn their hull shape off, so they drop out by
  themselves.
- **Steering by adding arrows.** The wanted course is one arrow and every neighbour adds a push
  away from itself. The sum is the new course. Flocks of birds in games work this way.
- **Children get `_ready()` before their parent.** `Health` fills itself up before the crab's
  own `_ready()` runs. So after raising `max_health`, the crab has to call `restore()`.
- **Scales rather than new numbers.** The spawner sets `health_scale = 1.1` instead of "55
  health", so the crab's real stats stay in one place: its own scene.
- **Tween steps run in order**: fade in, `tween_interval()` to wait, fade out. Keep a reference
  to the tween and `kill()` it before starting a new one, or the old one keeps running.
- **The golden angle.** Turning 137.5° between spawns keeps any few crabs in a row well spread
  out, whatever their number. Sunflowers place their seeds the same way.
- **A bug that only whole runs could show**: in 4 of 10 simulated runs, the last crab and the
  player chased each other round the same circle forever, just out of attack range. Every
  part worked on its own. That's where the crab's patience comes from.

### Key files

- `scenes/world/wave_spawner.gd`: `_physics_process()`, `_spawn_crab()`, `_on_crab_sunk()`
- `scenes/world/main.gd`: `_on_wave_started()`, `_on_wave_cleared()`
- `scripts/components/broadside_ai.gd`: `_steer_clear()`, and `patience` in `_update_state()`
- `scenes/ui/wave_banner.gd`: `announce()`

### Before moving on, make sure you understand

- What each of the spawner's three phases waits for.
- Why the spawner doesn't repair the ship itself.
- What the Lookout's empty layer and `enemy` mask each do.
- Why the crab calls `_health.restore()` in its `_ready()`.

---

## Step 11: Floating gold (2026-12-22)

### What was built

- **`GoldCoin`** (`scenes/pickups/gold_coin.tscn`): tossed out of the wreck, floats and rocks on
  the water for 30 s, blinks for the last 6 s, then sinks.
- **`LootDrop`** (`scripts/components/loot_drop.gd`), a component on the crab ship: scatters 10
  gold in 5 coins around the spot where it went down.
- **`PickupMagnet`** (`scripts/components/pickup_magnet.gd`), a component on Old Barnacle: coins
  within 170 px fly aboard.
- **`GoldCounter`** (`scenes/ui/gold_counter.tscn`): this run's gold on the HUD. `main.gd` keeps
  the count; restarting sets it back to 0. Saving it comes in step 12.
- A new collision layer, **`pickup`** (6), and a **`Pickups`** container in the main scene. It
  sits above the ships in the tree, so coins are drawn underneath them.

How much of the dropped gold simulated players brought home, by the magnet's reach:

| Reach | Ignoring coins | Steering for coins |
|---|---|---|
| 120 px | 25% | 76% |
| **170 px (chosen)** | 42% | 83% |
| 220 px | 69% | 92% |

At 170 px you always get something, and going after the rest is worth the detour.

### Concepts

- **Who finds whom?** The coin could look for the ship, or the ship for the coin. Here the
  magnet looks (mask `pickup`) and coins only wait (empty mask), just like cannonballs and
  hurtboxes. Coins never need to know what a ship is, and a bigger reach is one number on
  the ship.
- **The path of a coin**: magnet's `area_entered` → `coin.attract(magnet)` (call down) → the
  coin flies → `collected` → magnet's `gold_collected` → ship's `gold_collected` → `main.gd`
  adds it up → HUD. Every arrow after the flight is a signal going up.
- **`call_deferred()`**: a crab sinks in the middle of a physics step, because a cannonball hit
  it. New physics objects can't safely be added there. `_scatter.call_deferred(at)` runs the
  function at the end of the frame. It is `set_deferred()` from step 5, for a whole function.
- **Claiming**: a coin can leave the magnet's circle and enter it again while it is still in the
  air. `is_claimed()` stops it from being connected, and counted, twice.
- **Sharing out whole numbers**: 10 gold in 4 coins can't be 2.5 each. Giving each coin
  `ceili(gold_left / coins_left)` yields 3, 3, 2, 2, which always adds up exactly.
- **Always catching up**: a coin flying at a fixed speed could trail behind a fast ship forever.
  It speeds up all the way instead, so it always arrives.
- **Tree order and `z_index`**: floating coins are drawn under the ships because `Pickups`
  comes first in the tree. While flying, a coin sets `z_index = 10` so it hops on deck over the
  top.
- **A `static func` for drawing**: `GoldCoinVisuals.draw_coin()` draws a coin on any
  `CanvasItem`. The sea and the HUD share it, so the icon always matches.

### Key files

- `scenes/pickups/gold_coin.gd`: the four phases and `_fly()`
- `scripts/components/loot_drop.gd`: `drop()` and `_scatter()`
- `scripts/components/pickup_magnet.gd`: `_on_area_entered()`
- `scenes/world/main.gd`: `_on_gold_collected()`

### Before moving on, make sure you understand

- Why the coin has an empty mask and the magnet has an empty layer.
- Why the coins are scattered with `call_deferred()`.
- What would go wrong without `is_claimed()`.
- Why the coin speeds up as it flies.

---

## Step 12: Saving and the run summary (2026-12-22)

### What was built

- **`GameState`** (`scripts/game_state.gd`), the project's first **autoload**: the player's
  treasure, which survives restarts and closing the game.
- **`SaveData`** (`scripts/save_data.gd`): static helpers that read and write `user://save.cfg`.
- **Gold is saved the moment a coin comes aboard**, not at the end of the run. The plan was to
  save when a run ends, but a run can end in many ways: sinking, restarting, closing the window,
  Stop in the editor, a crash. Saving right away covers them all with one line.
- **The game-over screen is now a run summary**: wave reached, ships sunk, time afloat, gold
  plundered, and the treasure counting up.

Tested in separate launches: gold survives the game being killed mid-run. A damaged save is
copied to `save_broken.cfg` instead of being lost, and nonsense values ("lots", -50) count
as 0. Saving takes about 0.1 ms.

### Concepts

- **An autoload** is a node Godot creates once at launch, before the first scene, and keeps when
  scenes change or reload. Scripts reach it by name: `GameState.gold`.
  - It suits things that are truly global and outlive a scene. Overused, it lets anything
    change anything, which makes bugs hard to trace. So the run's score stays in `main.gd` and
    the wind stays a node in the sea.
  - The script has no `class_name`: the autoload's name would clash with it.
- **`user://`** is the game's own folder for saves and settings. `res://` is the project, and
  it is read-only in an exported game. On Linux, `user://` is
  `~/.local/share/godot/app_userdata/Shell & Plunder/`. In the editor: Project → Open User Data
  Folder.
- **`ConfigFile`** reads and writes a small text file of sections and keys.
  - `get_value("treasure", "gold", 0)` returns 0 when the key is missing, so a save from an
    older version still loads after new things are added.
  - JSON would work too, but it turns every number into a float.
- **Write, then rename.** Writing straight over the save could leave half a file if the power
  goes out. A new file is written next to it and then renamed over it, so there is always one
  complete save.
- **Don't trust a file.** Anyone can edit it. `_load()` checks the type and the range before
  using a value. That's what `is int` and `maxi(..., 0)` are for.
- **`Variant`** is the type that can hold anything. A value from a file has to start as one,
  because nobody knows yet what is in it.
- **`tween_method()`** calls a function with every value between two numbers. That's how the
  treasure counts up.
- **`GridContainer`** lays its children out in rows with a fixed number of columns: a label, its
  value, the next label, its value.

### Key files

- `scripts/game_state.gd`: `add_gold()`, `_load()`, `_save()`
- `scripts/save_data.gd`: `read()` and `write()`
- `scenes/world/main.gd`: `_on_gold_collected()`, the two different golds
- `scenes/ui/game_over_screen.gd`: `open()`

### Before moving on, make sure you understand

- The difference between `gold` in `main.gd` and `GameState.gold`.
- Why the treasure survives `reload_current_scene()` but the run's gold doesn't.
- The difference between `res://` and `user://`.
- Why the save is written to a temporary file first.

---

## Step 13: The home cove and the first upgrade (2026-12-22)

### What was built

- **The home cove** (`scenes/cove/home_cove.tscn`): Old Barnacle moored at a pier, a shop panel
  and a "Set sail!" button. The game now opens here.
- **`Upgrade`** (`scripts/upgrade.gd`), a custom resource, and the first one:
  `data/upgrades/hull.tres`. "Sturdier shell" has 5 levels of +20 health, for 40, 70, 110, 160
  and 220 gold. These prices are a first guess; step 14 balances them.
- **`GameState`** now also keeps the upgrade levels, and `buy_upgrade()` pays, raises the level
  and saves.
- **`main.gd`** gives the ship its extra health at the start of every run.
- **`UpgradeCard`** and **`LevelPips`** for the shop, and button styles in the UI theme.
- **R now means "go home"** on the pause and summary screens. The Input Map action was renamed
  from `restart` to `go_home`.

The whole loop works: sail → sink → summary → cove → upgrade → sail out stronger.

### Concepts

- **A custom `Resource`** is a bundle of data with its own Inspector. Nodes *do* things in a
  scene; resources *describe* things in a file. `upgrade.gd` says what an upgrade consists of,
  and every `.tres` file is one filled-in form.
  - Changing a price means changing a number in the Inspector, not code. A fourth upgrade in the
    shop will be a fourth file.
- **Description and progress are separate.** The `.tres` says what level 3 costs. `GameState`
  says you own 2 levels. The first is the same for every player, the second is yours.
- **One slice from end to end.** This step built one upgrade completely, from the button to the
  health bar, rather than four upgrades halfway. That shows early whether all the parts fit.
- **Changing scenes**: `change_scene_to_file()` throws away the current scene and loads another.
  Autoloads stay, so `GameState` is how the cove and the sea share what they know.
- **`@export_file`** stores the *path* of a scene. The cove leads to the sea and the sea leads
  to the cove. If each held the other as a `PackedScene`, loading one would need the other to be
  loaded first, round and round.
- **`Button`, `pressed` and focus.** One `pressed` signal covers a mouse click, Enter and a
  gamepad's A. Without a mouse, one button always has the **focus** and the arrows move it.
  `grab_focus()` picks the first one; without it, a keyboard player is stuck.
- **A card reports, the shop decides.** `UpgradeCard` emits `buy_requested` and never touches the
  gold. The cove asks `GameState`, which checks the price itself, so no button can cheat.
- **Drawing the same shape many times.** The beach is one land shape drawn five times, each
  shifted a little: two bands of shallow water, white foam, wet sand, dry sand.
- **Reusing a `Visuals` node.** The moored turtle is only Old Barnacle's drawing script, with no
  ship around it. That works because the art never depended on the ship's logic.

### Key files

- `scripts/upgrade.gd` and `data/upgrades/hull.tres`
- `scripts/game_state.gd`: `can_buy()` and `buy_upgrade()`
- `scenes/cove/home_cove.gd`: `_ready()`, `_refresh()`
- `scenes/world/main.gd`: `_apply_upgrades()`, `_go_home()`

### Before moving on, make sure you understand

- The difference between a resource and a node.
- What is stored in `hull.tres`, and what is stored in the save file.
- Why the two scenes hold each other's path rather than a `PackedScene`.
- Why `GameState` checks the price although the button is already disabled.

---

## Step 14: Three more upgrades and the balance of v0.2 (2026-12-22)

### What was built

- **Three new upgrades**, each a `.tres` file with an icon in `data/upgrades/`:

| Upgrade | Per level | Start → level 5 | Prices |
|---|---|---|---|
| Sturdier shell | +20 health | 100 → 200 | 30, 60, 100, 160, 230 |
| Bigger sails | +15 px/s | 250 → 325 px/s | 40, 70, 110, 160, 220 |
| Drilled crew | −0.22 s | 2.2 → 1.1 s | 30, 50, 80, 120, 170 |
| Heavier cannonballs | +3 damage | 10 → 25 | 60, 110, 170, 240, 320 |

- **Bigger sails improve everything about sailing.** `ShipMotor.add_speed()` raises acceleration,
  braking and turning by the same share as the top speed.
- **Crabs charge.** A crab that loses its patience now sails straight in, instead of turning
  round as in step 10.
- Version **0.2.0**.

### Balance, by simulation

Scripted players played whole careers: run, shop, run again, until everything was bought.

- Without upgrades they reach waves 2 to 5, with everything waves 7 to 11. Waves never stop
  growing, so even a maxed ship sinks in the end.
- Buying everything took good players about 40 minutes of sailing: 12 long runs or 24 short ones.
- The first version had two problems. Damage alone was worth 3 waves, so it became more
  expensive. Reload alone was worth almost nothing, so it became stronger and cheaper. The
  scripted players shoot once and drift off, so they probably underrate it.

### Concepts

- **The second time is cheap.** Hull health took a resource type, a shop, cards and saving. The
  next three upgrades each needed a file, an icon, a method on the ship and one line in
  `_apply_upgrades()`. When adding something is this easy, the structure fits.
- **An upgrade must never feel worse.** Turn radius = speed ÷ turn rate. Raising only the speed
  would have made every turn 30% wider. Scaling everything together makes turns a bit tighter
  instead: 184 px without the upgrade, 161 px at level 5.
- **Breakpoints.** A crab has 50 health. 10 damage needs 5 hits, 13 needs 4, 17 needs 3. At +2 per
  level, the first level (12) would still need 5 hits: paid for, and no difference. Damage only
  matters when it saves a whole hit.
- **Two dials: strength and price.** Something too strong can be made weaker or more expensive. A
  strong upgrade is fun, so damage kept its strength and the price went up.
- **Test the far end too.** A maxed ship was so fast that it and the last crab circled each other
  for minutes. Nobody would have seen that by testing a new game.

### Key files

- `data/upgrades/*.tres`: prices and strengths
- `scripts/components/ship_motor.gd`: `add_speed()`
- `scenes/player/old_barnacle.gd`: `add_max_health()`, `add_speed()`, `shorten_reload()`,
  `add_cannon_damage()`
- `scenes/world/main.gd`: `_apply_upgrades()`
- `scripts/components/broadside_ai.gd`: `_is_charging`

### Before moving on, make sure you understand

- Everything you would have to add for a fifth upgrade.
- Why `add_speed()` changes five values and not one.
- Why +3 damage is worth buying at level 1 and +2 is not.

---

## v0.2 complete

Steps 9 to 14 turned a single fight into a game that keeps going:

- crabs that fight properly, in waves that grow,
- gold to fetch, at some risk,
- a treasure and upgrades that are saved,
- a home cove to spend it in,
- and a reason for one more run.

New building blocks for later versions: the **`GameState`** autoload, **custom resources** for
game data, **`LootDrop`** and **`PickupMagnet`** for anything worth plundering, and a
**`WaveSpawner`** that knows nothing about the rest of the game.

---

## Step 15: One island (2026-12-22)

The first step of v0.3, the archipelago.

### What was built

- **`Island`** (`scenes/world/island.tscn`): a sandy island that makes its own shoreline from three
  numbers: `radius`, `roughness` and `shape_seed`. Ships bump into it and slide along the shore,
  without damage.
- **`IslandVisuals`**: shallow water, foam, sand, grass, pebbles and palms, all placed from the
  shoreline.
- **Cannonballs stop at land** with a puff of sand, for both sides. An island is cover.
- **Crabs only appear in open water.** With land on the chosen side, the spawner tries the next.
- **`PalmArt`**: the palm drawing moved out of the cove, so both places share it.

Crabs don't know about islands yet. They slide along the shore, and can get stuck when you hide
right behind the island. That is step 17.

### Concepts

- **`StaticBody2D`**: the third kind of body. `CharacterBody2D` is moved by our code, `Area2D` only
  notices things, and `StaticBody2D` never moves but stops whoever runs into it. The ships needed no
  new code: `move_and_slide()` already slides along anything in their mask, and `world` has been in
  their mask since they were made.
- **`CollisionPolygon2D`**: a collision shape made of any list of points, for shapes that aren't a
  circle, box or capsule. The code fills in the points.
- **One outline, two uses.** The same points make the collision shape and the picture, so what you
  see is what you bump into.
- **A seed.** `RandomNumberGenerator` makes numbers that look random but follow from its `seed`.
  The same seed gives the same island every time, so one number describes a whole island.
- **Adding waves.** The shore is a circle pushed in and out by five sine waves. Each fits a whole
  number of times into the circle (2, 3, 4, 5 and 7 bumps), so the end meets the start without a
  jump.
- **`@tool` and setters.** `var radius: float = 280.0: set(value):` runs code whenever the value
  changes. Together with `@tool`, the island reshapes itself while you drag a number in the
  Inspector.
- **Bit masks.** Layers are stored as one number: layer 1 is 1, layer 2 is 2, layer 3 is 4, layer 5
  is 16. `mask |= 16` adds layer 5, and `layer & 16` asks "is layer 5 in there?".
- **Asking the physics world.** `direct_space_state.intersect_shape()` answers "what would a circle
  here touch?" right away, without adding a node. It belongs in `_physics_process`.

### A bug worth remembering

The first cannonballs flew straight through the island. They had **Monitorable** switched off, as a
small saving. Godot then treats the area as static, and it never checks two static things against
each other. A test that counted the stopped balls showed it: 0 of 12.

### Key files

- `scenes/world/island.gd`: `_make_shore()`
- `scenes/world/island_visuals.gd`: `_draw()`, `_grown()`
- `scenes/projectiles/cannonball.gd`: `_on_body_entered()`
- `scenes/world/wave_spawner.gd`: `_find_open_side()`, `_is_open_water()`

### Before moving on, make sure you understand

- When to use `CharacterBody2D`, `Area2D` and `StaticBody2D`.
- Why the same `shape_seed` always gives the same island.
- Why the ball must ignore bodies that aren't on the `world` layer.

---

## Step 16: The archipelago (2026-12-22)

### What was built

- **`Archipelago`** (`scenes/world/archipelago.gd`): fills a round sea with about 12 islands, new
  every run. The start stays clear, and the first island always lies ahead of the ship.
- **`SeaCurrent`** (`scenes/world/sea_current.gd`): beyond the edge of the map, the water runs back
  toward the middle. It pushes the player and the crabs alike.
- **The ocean shows the edge**: darker water with streaks of foam running inward.
- **Only visible islands are animated.**
- `main.gd` holds the size of the map (`map_radius`) and hands it to the islands, the current and
  the ocean, so there is one number to change.

### Concepts

- **Procedural generation** means that rules make the content, not a designer. The work moves from
  "where does this island go?" to "what makes a good map?".
- **Best of several tries.** Each island tries 20 random spots and takes the one with the most open
  water around it. One random spot each would leave clumps and big holes; a grid would look
  artificial.
- **`sqrt(randf())` for a circle.** A ring far out has more room than one near the middle. With a
  plain random distance, the islands would crowd together around the start.
- **A map seed** decides everything: sizes, places and the seed of every island. `map_seed = 0`
  picks a new one each run. Any other number brings back the same map, handy for hunting a bug.
- **Checking rules by the hundred.** Nobody can look at 400 maps, but a script can: no channel was
  narrower than 500 px, and no island was too close to the start.
- **`VisibleOnScreenEnabler2D`** switches a node off while it is outside the screen. Twelve islands
  redrawing their surf and palms took 21 ms per frame, more than the 16.7 ms there are at 60 fps.
  With only the visible ones it is 3 ms.
- **Measure first.** The game still looked fine with one island. Timing a frame showed the problem,
  and also that the fix worked.
- **A soft wall.** The current is just one more thing added to a ship's motion, next to the wind.
  It gets stronger the farther out you go, so there is no sudden stop.
- **`resource_local_to_scene`** gives every instance of a scene its own copy of a resource. Without
  it, the cove and the sea would share one ocean material, edge included.

### Key files

- `scenes/world/archipelago.gd`: `generate()`, `_find_spot()`
- `scenes/world/sea_current.gd`: `get_current()`
- `scripts/components/ship_motor.gd`: `next_velocity()`, the line with `drift`
- `scenes/world/ocean.gdshader`: `streak()` and part 3 of `fragment()`
- `scenes/world/main.gd`: `_ready()`

### Before moving on, make sure you understand

- Why each island tries several spots, and what more or fewer tries would change.
- What you would do to play the same map twice.
- Why the current gets stronger little by little.

---

## Step 17: Smarter crabs (2026-12-22)

### What was built

- **`CourseFinder`** (`scripts/components/course_finder.gd`): give it the heading you want, and it
  answers with the nearest one that isn't blocked by land.
- **Crabs sail around islands.** With land between them and Old Barnacle, they hold their fire and
  come round first.
- **Coins always land in the water.** Before, 17% of the coins from a wreck beside a beach landed on
  the sand.
- **`OpenWater`** (`scripts/open_water.gd`): one small helper that answers "is this spot free of
  land?". The wave spawner and the coins both ask it.

With the ship parked right behind an island, measured over 10 runs of a minute:

| | Before | After |
|---|---|---|
| Crab gets its first hit in | 6 to 50 s, and 3 of 10 never did | 7 to 11 s |
| Time spent scraping along the shore | 44 to 98% | 0 to 5% |

### Concepts

- **`ShapeCast2D`** slides a shape along a line and tells what it would hit. A `RayCast2D` does the
  same with a line that has no width, so it sees gaps a ship doesn't fit through. Here it is a circle
  a bit wider than the crab.
- **Feelers.** Try the wanted course. If it is blocked, try 12° to each side, then 24°, and so on.
  The first clear one wins. The crab doesn't plan a route: it takes the best next bit, 60 times a
  second, and that adds up to a route.
- **Stay with your choice.** Once a crab goes round one side, it looks at that side first.
  Otherwise it could change its mind in front of the island, again and again. The three states of
  the brain use the same idea (hysteresis, step 6).
- **Wishes in layers.** The state says where to go, the neighbours bend that course a little, and
  the `CourseFinder` has the last word: land always wins.
- **Pathfinding, and why not.** Godot also has a `NavigationAgent2D`, which plans the whole route
  over a map of where ships can go. That is the right tool for mazes. Our islands are far apart and
  round, so feelers are enough, and nothing has to be worked out when a new map is made.
- **Sharing a question.** When a second place needed "is this open water?", the code moved into a
  helper, so there is one answer to keep right.

### A bug worth remembering

At first, some crabs sailed into a beach and stayed there, nose against the sand. A cast **ignores
what it starts inside of**. With the circle already touching the shore, the "am I touching land?"
check never said yes, every course looked blocked, and "then turn round" pointed the crab at the
island. The average over all runs looked fine. One run out of six showed it.

### Key files

- `scripts/components/course_finder.gd`: `find_heading()`, `_detours()`
- `scripts/components/broadside_ai.gd`: `think()`, `_target_is_hidden`
- `scripts/open_water.gd`
- `scripts/components/loot_drop.gd`: `_find_landing()`

### Before moving on, make sure you understand

- Why the feeler is a circle and not a line.
- What would happen without `_side`.
- When feelers are not enough, and you need real pathfinding.

---

## Step 18: The minimap (2026-12-22)

### What was built

- **`Minimap`** (`scenes/ui/minimap.tscn`): a round sea chart in the bottom-right corner with the
  whole map on it. A green arrow is Old Barnacle, red dots are crab ships, and the pirate flag is
  where the run began. The harbour will be there in step 21.
- **Exploring**: every island is a "?" until the ship has been within 600 px of its shore. From then
  on the map shows its real outline.
- Crabs show up on the whole map, so the last one of a wave can't hide. A sinking crab disappears
  from it at once.

### Concepts

- **From world to chart.** The world is 8,800 px wide, the chart 184. Multiply every position by
  the same factor (`CHART_RADIUS / _map_radius`), add the chart's middle, and you have the spot on
  the chart. A minimap is that one line, used for everything.
- **Drawing or a second camera.** Godot can also film the world from high up with a `SubViewport`
  and a second `Camera2D`. That shows the real picture, but tiny: the turtle would be 4 px long. A
  chart drawn with symbols can show what matters, and leave out what you don't know yet.
- **Knowing is part of the world.** `is_discovered` belongs to the island, not to the map on the
  screen. The `Archipelago` decides it, the minimap only shows it. Docking can use it too.
- **A widget that knows nothing about the game.** `show_map()` once, `show_ships()` every frame.
  It is the split from step 3 again: what changes rarely is pushed, what changes all the time is
  read.
- **`limit_length()`** shortens a vector that is too long and leaves the others alone. It keeps a
  ship past the edge of the map on the rim of the chart.
- **A typed `Dictionary`** (`Dictionary[Island, PackedVector2Array]`) looks something up by a key.
  Here it remembers the outline of each island, so it is worked out once and not 60 times a second.
- **`draw_string()`** writes text inside `_draw()`. Text stands on its *baseline*, the line under
  the letters, so centring it takes a small shift down.

### Key files

- `scenes/ui/minimap.gd`: `_to_chart()`, `_draw()`
- `scenes/world/archipelago.gd`: `_physics_process()`
- `scenes/ui/hud.gd`: `show_map()`, `_find_crabs()`

### Before moving on, make sure you understand

- How a position in the world becomes a position on the chart.
- Why the island remembers that it was discovered, and not the minimap.
- Why the map draws symbols and doesn't film the world.

---

## Step 19: Docking and treasure (2026-12-22)

### What was built

- **`DockZone`** (`scripts/components/dock_zone.gd`): a strip of water along the shore. A ship that
  stays in it, slower than 60 px/s, for 3 seconds has docked.
- **Treasure**: every island has a chest with 12 to 30 gold. The farther from the start, the more.
  After docking, the coins fly over to the ship, and the chest stays open and empty.
- **`DockPrompt`** (`scenes/ui/dock_prompt.tscn`): "Slow down to dock" beside an island, then a bar
  that fills up.
- **The minimap** shows a gold dot on islands that still have their treasure. Empty ones turn pale.
- **Longer breaks**: 25 s between waves instead of 6, and 15 s before the first. A visit to the
  nearest island takes 8 to 17 s.

### Concepts

- **`body_entered` and `body_exited`** together tell who is inside an area right now: remember the
  ship when it enters, forget it when it leaves.
- **Progress as a number from 0 to 1.** Each frame adds `delta / dock_time`, so after `dock_time`
  seconds it reaches 1. The bar on the screen shows the same number, without any conversion.
- **Wanted speed and real speed.** `velocity` is how fast a body *wants* to go.
  `get_real_velocity()` is how far it really got. A ship pressed against the beach under full sail
  wants 250 px/s, but lies still, so it counts as docked.
- **A component that reports, an owner that decides.** `DockZone` only says "this ship has docked".
  The island turns that into gold. In step 20, another island will turn the same signal into repairs.
- **Old parts, new use.** The treasure needed no new coin code: `LootDrop` learned to `throw()` from
  one spot to another, and `GoldCoin`, `PickupMagnet` and the gold counter do the rest.
- **`ProgressBar`** is a ready-made `Control` with a value between a minimum and a maximum. The theme
  gives it our colors.
- **Risk and reward.** Docking means giving up your speed, the best defence a ship has. Far islands
  pay more, but they are a long way from home. A choice like that is worth more than extra gold.

### Key files

- `scripts/components/dock_zone.gd`: `_physics_process()`
- `scenes/world/island.gd`: `_on_docked()`
- `scenes/world/archipelago.gd`: the treasure in `generate()`, `get_current_dock()`
- `scenes/ui/dock_prompt.gd`: `show_docking()`

### Before moving on, make sure you understand

- The difference between `velocity` and `get_real_velocity()`.
- Why `DockZone` doesn't know anything about gold.
- How a coin gets from the chest to the gold counter, step by step.

---

## Step 20: The shipwright and the crab fort (2026-12-22)

### What was built

- **`Landmark`** (`scenes/landmarks/landmark.gd`): what stands on an island. An island is now land
  plus one landmark, and there are three kinds:
  - **`TreasureChest`**: 12 to 30 gold, as before.
  - **`Shipwright`**: repairs half of the full health, once. With a whole ship, the visit is saved
    for later.
  - **`CrabFort`**: a tower whose cannons follow the ship. It takes 120 damage to destroy, and then
    the chest inside can be taken: 60 gold.
- Every map has two shipwrights and two forts. Forts keep away from the start.
- The minimap shows a coin, a blue cross or a red tower.
- **A bump costs speed.** Before, a ship that hit something head-on lay still but kept its old
  `velocity`, and shot off as soon as it turned.

### Concepts

- **A base class.** `Landmark` lists the questions: `can_visit()`, `visit()`, `get_hint()`,
  `get_symbol()`. Each kind `extends Landmark` and *overrides* them with its own answers. The island,
  the sign and the map ask the questions without knowing which kind they are talking to. A fourth
  kind needs no change in any of them, apart from its own symbol on the map.
- **Inheritance or composition?** Use inheritance when things answer the same questions in different
  ways, and composition when a thing *has* something. The fort is a landmark, and it has a battery, a
  hurtbox, health and a chest. That is why the chest is a child of the fort and not its parent class.
- **Old parts, new enemy.** The fort's guns, hits, flash and chest are the components from steps 4,
  5 and 19. Only the turning tower is new.
- **`rotate_toward()`** turns an angle toward another by at most a given step, the short way round.
  With 60° per second, a fast ship close by can outrun the cannons.
- **Whom the ball meets first.** Cannonballs stop at land, so one could never reach a tower in the
  middle. The part of the fort that can be hit is a ring that starts 24 px *before* the shore, and
  the palisade along the beach shows why. The fort's own balls ignore land
  (`projectile_blocked_by = 0`).
- **Refactor first, then add.** The chest moved into its own scene before there was a second kind,
  and the old tests had to give exactly the same results. Only then came something new.

### Balance so far

A scripted captain circling a fort needs 10 s and loses 40 of 100 health without upgrades. With
everything bought it is 4 s and 12 of 200.

### Key files

- `scenes/landmarks/landmark.gd` and the three kinds beside it
- `scenes/landmarks/crab_fort.gd`: `settle()`, `_physics_process()`
- `scenes/world/archipelago.gd`: `_pick_kind()`, `_make_landmark()`
- `scenes/player/old_barnacle.gd`: the lines after `move_and_slide()`

### Before moving on, make sure you understand

- What a base class is, and what overriding means.
- Why the fort *has* a chest and *is* a landmark.
- What you would need for a fourth kind of island.

---

## Step 21: Sailing home, and version 0.3.0 (2026-12-22)

### What was built

- **`Harbour`** (`scenes/landmarks/harbour.gd`): a small island beside the start, the same on every
  map, with a hut and a solid pier. Sailing back and docking there ends the run safely. The map
  marks it with the flag.
- **A quarter of a run's gold is at risk.** It is lost when Old Barnacle sinks or the run is given up
  with R. The pause screen says what giving up would cost, and the summary what went down with the
  ship. The treasure from earlier runs is never touched.
- The summary has two endings: "Shipwrecked!" and "Home safe!".
- **Version 0.3.0.**

### Concepts

- **A rule without special cases.** The first idea was to take a quarter away when the ship sinks.
  But then giving up needs the same line, and closing the window in the last second would save
  everything. So it works the other way round: three quarters of every coin go into the treasure at
  once, and coming home adds the rest. However a run ends, the part at risk was never banked.
- **The base class pays off.** The harbour is a fourth `Landmark`. Docking, the sign and the map
  needed almost nothing new.
- **State that belongs to one kind stays in that kind.** Every run starts at the pier, so the
  harbour only takes visits after the ship has been away. The `DockZone` knows nothing about it: it
  asks `can_visit()`, as it does everywhere.
- **Risk and reward.** Every wave brings more gold than the last, and more danger. A roguelite gets
  interesting when stopping is a real option.

### A bug only the bot found

One simulated run "went home" after 30 seconds. The ship was pinned against the harbour in a fight,
under full sail but lying still, and that counts as docking. At a treasure island this is handy. At
home it ended the run. Now the sails must be down there, which nobody does by accident.

### Balance, by simulation

The bot learned to visit islands, storm forts, get repairs and turn for home when hurt.

- Without upgrades, a run brings about 45 gold from fighting alone and 120 with islands.
- Buying everything takes about 67 minutes of sailing when every run ends at the bottom of the sea,
  and 50 when the bot sails home in time: 10 to 16 runs. Step 14 measured 40 for good players.
- So the prices from step 14 stay as they are.

### Key files

- `scenes/world/main.gd`: `_bank_gold()`, `_end_run()`
- `scenes/landmarks/harbour.gd`: `can_visit()`, `settle()`
- `scenes/world/archipelago.gd`: `_add_harbour()`
- `scenes/ui/game_over_screen.gd`: `open()`

### Before moving on, make sure you understand

- Why closing the window in the middle of a run costs exactly as much as sinking.
- Why the harbour says no at the start of a run.
- Where you would change how much is at risk.

---

## Step 22: Sound (2026-12-22)

The first step of v0.4. The crew comes next, but the game was still silent.

### What was built

- **14 placeholder sounds**, made by code (`tools/make_sounds.gd`) the way the placeholder art is drawn
  by code. To use a recording instead, replace the file in `assets/audio/` and keep its name.
- **`EffectSound`** (`scripts/components/effect_sound.gd`): a sound with a place in the world. It sits in
  the cannon smoke, the hit burst and the splash, so everything that uses those effects can be heard:
  Old Barnacle, crabs, forts and barrels.
- **`CoinSound`**: coins that come aboard quickly climb up a scale.
- A seashell horn for each wave, a tune when it is cleared, and one for each ending of a run.
- **M** switches all sound on or off, and the choice is saved.

### Concepts

- **What a sound is.** A list of numbers: where the loudspeaker is, 44100 times a second. A smooth
  wave is a tone and random numbers are noise. A cannon is noise that quickly gets duller, plus a low
  tone that falls.
- **Three kinds of players.** `AudioStreamPlayer2D` has a place: far away is quieter, and left is left.
  `AudioStreamPlayer` is the same everywhere, for the screen and the tunes. An `AudioStreamPolyphonic`
  plays several sounds in one player, each at its own pitch.
- **Buses** are like the sliders of a mixing desk (the Audio tab at the bottom of the editor). Every
  player sends its sound to `Effects` or `Ambience`, and both run into `Master`. Muting `Master` mutes
  everything. A **limiter** sits there too, so ten cannons at once don't distort.
- **Never the same twice.** The same bang over and over sounds like a machine, so each one is up to 12%
  higher or lower. Bigger bursts use the same file, slower and deeper.
- **An effect must outlive its picture.** Smoke is gone after 0.6 s, but the bang takes 1.1 s. Removing
  the node would cut the sound off, so the effect hides first and frees itself later.

### Good to know

Sounds that are still playing when the program quits make Godot print `ObjectDB instances were leaked
at exit` and `resources still in use at exit`. It is harmless: the computer takes everything back anyway.

### Key files

- `tools/make_sounds.gd`: start with `_make_cannon()`
- `scripts/components/effect_sound.gd`, `coin_sound.gd`
- `scripts/game_state.gd`: `set_sound_on()`
- `default_bus_layout.tres`: the mixing desk

### Before moving on, make sure you understand

- Which sounds have a place in the world, and which don't.
- Why the cannon's sound is in the smoke and not in the ship.
- What a bus is good for.

---

## Step 23: Boomer, the first crew member (2026-12-22)

### What was built

- **`CrewMember`** (`scripts/crew_member.gd`): a resource like `Upgrade`, one file per turtle in
  `data/crew/`. It holds the name, the portrait, the shout and the ability's scene.
- **`CrewAbility`** (`scripts/components/crew_ability.gd`): the base class of all abilities. It takes
  care of the waiting time and refuses a call that would do nothing.
- **`DoubleLoad`** (`scenes/crew/double_load.tscn`): Boomer's ability. Both broadsides are loaded again
  at once, so you can fire, press **1** and fire again. After that Boomer needs 20 seconds.
- **`CrewBadge`** and **`CrewShout`**: the face beside the cannons, and the shout above the ship.
- For now Boomer is always aboard. `main.gd` has a `crew` list in the Inspector.

### Concepts

- **A scene inside a resource.** `boomer.tres` holds a `PackedScene`: the data says *which* behavior
  belongs to Boomer, without knowing what it does. The ship makes the scene and calls `use()`.
- **Template method.** `use()` in the base class is the same for everyone: check, start the clock, play
  the sound, act, report. Only the step `_act()` is left empty for each ability to fill in. The
  landmarks override whole answers; here only the middle of a fixed routine changes.
- **Cooldown.** A number counts down in `_physics_process`. It stops while the game is paused, because
  the ability stops too.
- **Say no properly.** A call at the wrong moment does nothing, but the badge shakes. Without that, it
  feels as if the key were broken.
- **From the world to the screen.** The HUD ignores the camera. `get_canvas_transform()` is what the
  camera does, so multiplying with it gives the ship's place on the screen for the shout.
- **Old code meets new rules.** A volley takes 0.14 s to roll out, and nobody could fire again within
  that time, so `fire()` could safely forget the rest of the last one. Boomer makes it possible, and
  two cannonballs would have vanished.

### Balance, by simulation

Ten runs each, fighting only. With Boomer the bot got 0.6 to 0.7 waves further and brought in about 30%
more gold. Cooldowns of 14 and 10 seconds hardly added more, so it stays at 20.

### Key files

- `scripts/components/crew_ability.gd`: `use()`
- `scenes/crew/double_load.gd`: everything that is special about Boomer
- `scenes/player/old_barnacle.gd`: `take_aboard()`, `CREW_ACTIONS`
- `scripts/components/cannon_battery.gd`: `load_now()`, `fire()`

### Before moving on, make sure you understand

- What is in `boomer.tres`, and what is in `double_load.tscn`.
- Which parts of `use()` every ability shares.
- Why the badge shakes when both broadsides are already loaded.

---

## Step 24: Patch, Gale and Misty (2026-12-22)

### What was built

- **`LastingAbility`** (`scripts/components/lasting_ability.gd`): the base for abilities that go on for
  a while and wear off. It extends `CrewAbility`, so the cooldown and the refusing come along.
- **`QuickRepair`** (Patch, the carpenter): 25 health over 4 seconds, every 45 seconds. Refused when
  the hull is whole.
- **`TailWind`** (Gale, the navigator): 4 seconds of strong wind from right behind the ship, every 20
  seconds. Refused when the sails are down.
- **`SmokeScreen`** (Misty, the smoke maker): 6 seconds of smoke, every 35 seconds. Crabs and forts lose
  sight of the ship, stop and show a question mark. Firing gives the ship away.
- For now Patch and Gale are aboard. `crew` on the `Main` node in `main.tscn` decides who sails.

### Concepts

- **Three layers of one idea.** `CrewAbility` knows about cooldowns, `LastingAbility` adds a clock that
  runs out, and `SmokeScreen` only says what smoke does. Each layer calls the empty functions of the
  next one: `use()` calls `_act()`, which calls `_begin()`.
- **`super()`.** `LastingAbility` has its own `_physics_process()`, which replaces the one it inherits.
  `super(delta)` runs that one too. Without it the cooldown would never count down.
- **Clean up in one place.** An effect can end because time is up, because the ship fires, sinks or
  docks. All of them go through `_finish()`, so the wind can't blow forever by mistake.
- **Particles.** A `CPUParticles2D` node draws many small pictures that are born, move and fade. A
  `Gradient` sets the color over a particle's life, a `Curve` its size. **Local Coords** decides whether
  particles move along with the ship (Patch's plus signs, Gale's streaks) or stay where they were
  born (Misty's smoke).
- **Whole numbers and small steps.** 25 health over 240 frames is 0.1 a frame, and health is a whole
  number. So Patch works out how much is due *by now* and gives what is still missing.
- **Changing what others know.** Misty doesn't touch a single crab. The ship says `is_in_smoke`, and each
  crab and fort decides for itself what that means. A crab simply hands its `BroadsideAI` no target,
  and idling without one was already there.

### Balance, by simulation

One crew member at a time, no upgrades. "Fighting" is 16 runs each, "islands" is 12 runs each with
treasure, forts and sailing home when hurt.

| Aboard | Fighting: wave | gold | Islands: wave | gold |
|---|---|---|---|---|
| nobody | 3.4 | 74 | 2.9 | 112 |
| Boomer | 3.9 | 87 | 3.2 | 112 |
| Patch | 4.4 | 107 | 3.8 | 170 |
| Gale | 3.6 | 74 | 3.1 | 125 |
| Misty | 3.6 | 67 | 3.4 | 134 |

Patch is clearly the strongest. The gaps between the others are small enough to be luck, and the bot
never uses the smoke to get away or the wind to dodge. The final tuning comes in step 28.

### Key files

- `scripts/components/lasting_ability.gd`
- `scenes/crew/quick_repair.gd`, `tail_wind.gd`, `smoke_screen.gd`: a few lines each
- `scenes/player/old_barnacle.gd`: `tail_wind`, `is_in_smoke`, `_stop_crew()`
- `scenes/enemies/crab_ship.gd`: `_has_lost_sight()`

### Before moving on, make sure you understand

- What `super(delta)` does in `LastingAbility`, and what would go wrong without it.
- Why the smoke stays behind while the plus signs come along.
- Where you would start to add a fifth crew member.

---

## Step 25: the crew board (2026-12-22)

### What was built

- **Two tabs** on the cove's panel: **Shipwright** (the shop) and **Crew**. The crew tab has a
  `CrewCard` for everyone who can join, with a button to come aboard or go ashore.
- **Two badges by the pier** show who sails on the next run, and with which key. A plus sign is an
  empty place.
- **`CrewRoster`** (`data/crew/roster.tres`): the list of all crew members. The cove and the sea read
  the same file, so `main.tscn` no longer has a list of its own.
- **The save file** has a new section, `[crew]`, with `place_1` and `place_2`.

### Concepts

- **`ButtonGroup`.** Buttons with **Toggle Mode** on that share a group work like the station buttons on
  an old radio: pressing one lets go of the other. Listening to one of them is enough.
- **Adding to a save without breaking it.** `get_value("crew", "place_1", "")` has a third argument: what
  to use when the entry isn't there. A save from before the crew simply gives empty places.
- **Never trust a file.** Someone in both places, a number instead of a name, a turtle this version
  doesn't know: each has an answer, and none of them stops the game.
- **Save the id, not the resource.** The file says `gale`, and the roster finds the `CrewMember`. Names,
  pictures and numbers can change without touching anybody's save.
- **Places, not a queue.** With a simple list, sending the first one ashore would move the second one
  to key 1. Fixed places keep your fingers right.
- **Focus neighbors.** With arrow keys Godot goes to the nearest button in that direction. When the nearest
  isn't the best one, `focus_neighbor_left` (also in the Inspector, under Focus) names another.
- **One number, one place.** The card shows the cooldown from the ability's own scene, so it can't
  disagree with the game.

### Key files

- `scenes/cove/crew_board.gd`: `_on_card_chosen()`, `_find_free_place()`
- `scripts/game_state.gd`: `set_crew()`, and the crew part of `_load()`
- `scripts/crew_roster.gd`: `find()`
- `scenes/world/main.gd`: `_take_crew_aboard()`

### Before moving on, make sure you understand

- What happens when a save without a `[crew]` section is loaded.
- Why the save holds `gale` and not the whole crew member.
- Which part belongs to `CrewCard`, which to `CrewBoard` and which to `GameState`.

---

## Step 26: castaways (2026-12-22)

### What was built

- **`Castaway`** (`scenes/landmarks/castaway.tscn`): a new kind of landmark. A turtle jumps up and down
  beside a fire and an SOS made of stones. Dock there, and the turtle climbs aboard.
- **A goal on the map.** Smoke can be seen from anywhere, so this island is a **!** on the map from the
  start of the run.
- **Bringing them home.** Only docking in the harbour makes a crew member of the castaway, who takes an
  empty place on the ship right away. Sinking or giving up strands them on another island.
- **News in all the right places**: a line under the gold while someone is aboard, what giving up
  would cost on the pause screen, and what became of the castaway in the summary.
- **The crew board** shows who is still missing as a dark shape.
- The crew is no longer free: everyone starts out stranded. The save remembers who was rescued.

### Concepts

- **A new kind of an old thing.** The island, the docking, the sign and the map already worked with any
  `Landmark`. The castaway only overrides `visit()` and `get_symbol()`, and all of that came for free.
- **Signals that carry something.** `came_aboard(member)` hands the crew member along. The camp tells the
  `Archipelago`, which tells `main.gd`. Nobody has to go looking for who it was.
- **Default values for parameters.** `generate(map_radius, castaway = null)`: leave out the second one, and
  it is `null`. Everything that called `generate()` before still works.
- **Undo by not doing.** `main.gd` remembers the passenger, and `GameState.rescue()` is only called at the
  harbour. Sinking, giving up and closing the game need no code to take anybody away. The gold at
  risk works the same way.
- **A list of kinds.** Which island gets what used to be worked out from its number. Now a list is
  made first and then followed, so a new kind is one more line.
- **`pick_random()`** takes a random element of an array. It complains about an empty one, so ask
  `is_empty()` first.

### Measured

- On 300 maps, every one that should have a castaway has one, about 13 seconds of full sail from home.
- A bot that sails straight there and back brought someone home in 27 of 32 runs, in about a minute.
  That may be too easy; see step 28.

### Key files

- `scenes/landmarks/castaway.gd`
- `scenes/world/archipelago.gd`: `_list_kinds()`, `_make_landmark()`
- `scenes/world/main.gd`: `_pick_castaway()`, `_on_castaway_came_aboard()`, `_on_came_home()`
- `scripts/game_state.gd`: `rescue()`

### Before moving on, make sure you understand

- The way of `came_aboard` from the camp to the sign under the gold.
- Why there is no code that takes the castaway away when the ship sinks.
- What you would write to make a new kind of landmark.

---

## Step 27: the crew on deck (2026-12-22)

### What was built

- **`DeckHand`** (`scripts/deck_hand.gd`): one little turtle on deck, seen from above, with a hat in its own
  color. There is room for two crew members and a passenger beside the captain.
- **Moods.** They look around, **cheer** at good news, **duck** when the ship is hit and **get busy** when
  the captain calls them.
- **Words.** After a beaten wave one of them says something, and a castaway says thank you.
- **In the cove** they stand on deck as well, and cheer when someone comes aboard.

### Concepts

- **An object that isn't a node.** `DeckHand` extends `RefCounted`: no place in the scene tree, no
  `_process()`, and it disappears by itself when nobody uses it any more. `OldBarnacleVisuals` keeps a list,
  and calls `update()` and `draw()`. As child nodes they would always be drawn on top of the sail.
- **`_init()`.** The function that runs on `DeckHand.new(member, spot)`. It gets what is in the brackets.
- **A small state machine.** One `Mood` at a time, and a clock that brings back `CALM`. New news simply
  replaces the old mood, so nobody ducks and cheers at once.
- **Transforms on top of each other.** `ship * own` means: first place the turtle on the deck, then
  do whatever the ship does. That is how the crew sways, kicks back and sinks along with it.
- **`unbind(2)`.** `announced` sends a title and a detail, and `cheer()` takes nothing. `unbind(2)` drops
  the last two arguments, so the signal can be connected directly.
- **Out of step.** Each one starts its clock at a random time. With the same clock, they would move
  like one turtle.

### Key files

- `scripts/deck_hand.gd`: `set_mood()`, `draw()`
- `scenes/player/old_barnacle_visuals.gd`: `show_crew()`, `play_cheer()`, `play_work()`
- `scenes/world/main.gd`: everything that calls `cheer()`

### Before moving on, make sure you understand

- Why `DeckHand` isn't a node, and who calls its `update()`.
- What happens to a cheering turtle when a cannonball hits.
- What `ship * own` does, and what you would see with only `own`.

---

## Step 28: guards, balance and version 0.4.0 (2026-12-22)

### What was built

- **Guards.** Crab ships lie at anchor around the castaway's camp. One wakes up when you come close or hit
  it, shows a **!** and hunts you like any other crab. The first castaway has 1 guard, and every turtle you
  have rescued adds 2: 1, 3, 5, 7. They belong to no wave, so the waves go on as before.
- **A gentler Patch.** 20 health every 60 seconds, instead of 25 every 45.
- **The map** draws the castaway's **!** on top of the guards, so you see both.
- **Crabs off screen** are no longer redrawn.
- **Version 0.4.0**: the turtle crew is complete.

### Measured, not guessed

A bot played with a ship like the owner's (hull 4, reload 3, sails 3, cannons 2), 16 runs each:

| Ability | Wave reached | Gold |
|---|---|---|
| nobody | 4.7 | 125 |
| Gale | 4.9 | 128 |
| Misty | 5.3 | 148 |
| Boomer | 5.4 | 159 |
| Patch, before | 6.3 | 192 |
| Patch, now | 5.9 | 170 |

| Guards | Castaway brought home |
|---|---|
| 0 (with the old Patch) | 15 of 16 |
| 5 | 11 of 16 |
| 7 | 8 of 16 |
| 1, with a ship without upgrades | 12 of 16 |

With 16 runs, a difference of half a wave can still be luck. The bot also doesn't use Gale and Misty as
cleverly as a person can, so those two stay as they are until somebody has played with them for longer.

### Concepts

- **Balancing with numbers.** Change one thing, play many runs, compare the averages. A bot can say what is
  stronger. It can't say what is fun.
- **Difficulty that follows progress.** The number of guards comes from what you have achieved
  (`GameState.get_rescued_count()`), so a new player and an experienced one both get a fair fight.
- **Reusing an enemy.** A guard is the same `CrabShip` with `guard_distance` above 0. At anchor, its AI simply
  gets no target. Weighing anchor gives it one, and everything else already existed.
- **One function for the shared part.** `_make_crab()` prepares a crab for a wave and for guard duty, so
  neither can forget the wind or the place for the cannonballs.
- **Looking for the slow part.** Seven guards doubled the time per frame. Switching off one part after
  another showed that drawing was the cause. `VisibleOnScreenEnabler2D` stops the drawing script while
  a crab is out of view: from about 14 to 10.7 milliseconds. At 60 frames per second there are 16.7.

### Key files

- `scenes/enemies/crab_ship.gd`: `guard_distance`, `_weigh_anchor()`
- `scenes/world/wave_spawner.gd`: `post_guards()`, `_make_crab()`
- `scenes/world/main.gd`: `_post_guards()` and its three numbers
- `scripts/mark_art.gd`: the `?` and `!` over a crab (it was `puzzled_art.gd`)

### Before moving on, make sure you understand

- Why a guard at anchor doesn't need an AI of its own.
- Why sinking a guard doesn't end a wave.
- Why 16 runs say more than one, and still not everything.

---

## Step 29: the shell-tuck (2026-12-22)

The first step of v0.5, which gives Old Barnacle two ways to defend itself and an enemy that asks for them.

### What was built

- **Hide in the shell** with Space (gamepad A). For 1.5 seconds head, flippers and tail are inside, and
  cannonballs bounce off. You can't steer or fire meanwhile; the sails keep pulling. After that, the turtle
  needs 8 seconds of rest.
- **Bouncing cannonballs.** They fly off at an angle, can't hurt anybody any more and drop into the sea.
- **A badge** to the left of the cannons shows when it is ready. It is the crew's badge, which can now show
  any ability (`CrewBadge` became `AbilityBadge`).
- **Two sounds**: a soft thump for going in, and a hollow "bonk" for a ball on the shell.

### Concepts

- **A state machine with an `enum`.** `ShellTuck` is always in exactly one phase: READY, TUCKED or RESTING.
  With two separate variables like `is_tucked` and `is_resting`, both could be true by mistake. With one phase
  that can't happen.
- **A return value as an answer.** `Hurtbox.take_hit()` now says whether the strike got through. The hurtbox
  doesn't know what a cannonball is, and the ball doesn't know what a shell is, but the ball knows
  from the answer that it has to bounce.
- **`Vector2.bounce(normal)`.** Reflects a direction, like a ball off a wall. The normal is the direction
  straight away from the surface. The shell is round, so that is simply "from the middle to the ball".
- **Changing a collision mask during the game.** After a bounce, the ball only looks for land (`world`), so it
  can't find a hurtbox again. `set_deferred()` waits until the physics engine has finished with the hit.
- **Timing and meaning kept apart.** `ShellTuck` only counts. That cannonballs bounce off, that the helm is
  loose and that the crew ducks is decided by the ship, which listens to two signals.

### Key files

- `scripts/components/shell_tuck.gd`: the three phases
- `scripts/components/hurtbox.gd`: `is_armored`, `blocked`
- `scenes/projectiles/cannonball.gd`: `_bounce_off()`
- `scenes/player/old_barnacle.gd`: `_on_tuck_changed()`, `_read_controls()`

### Before moving on, make sure you understand

- Which phases `ShellTuck` goes through, and what makes it move on.
- How the ball finds out that it has to bounce.
- Why the ball's mask is changed with `set_deferred()`.

---

## Step 30: the dive (2026-12-22)

### What was built

- **Dive** by holding Shift (gamepad B). Cannonballs fly over, and crab ships sail over. Full lungs last 4
  seconds and take 8 seconds to fill again.
- **The price:** at most 60% of the top speed, no firing and no picking up gold. Islands still stop the ship, and
  crabs still see its shadow.
- **The air** is a row of bubbles over the ship that pop one by one. The last one trembles and turns red. The
  badge on the left shows how the lungs fill up again.
- **Coming up under a crab ship** pushes both apart, instead of making them jump.
- **One move ends the other:** Space under water brings the ship up and into its shell, and Shift lets a tucked
  turtle dive at once.

### Concepts

- **Layer and mask, switched during the game.** The *layer* is how others find the ship, the *mask* is what the ship
  finds. Under water it is on no layer, so crabs sail through. Its mask keeps only `world`, so islands
  still stop it.
- **Pressed or held.** Going under is an *event*: it happens once, when the key goes down
  (`_unhandled_input()`). Staying under is a *state*, so it is asked every frame (`Input.is_action_pressed()`).
  Waiting for a "let go" event would go wrong if you let go of the key during a pause.
- **A threshold against flickering.** Diving takes at least 25% air. Without that, an exhausted turtle
  would go down and come up again many times a second.
- **Asking the physics engine a question.** `intersect_shape()` tells which bodies are in a shape's way right now.
  As long as there is one, the ship isn't solid yet and pushes it aside.
- **`z_index`.** Decides what is drawn on top, no matter where a node is in the tree. Under water it is -1: below
  coins and ships, but above the ocean (-100).

### Key files

- `scripts/components/dive.gd`: the air
- `scenes/player/old_barnacle.gd`: `_on_dive_changed()`, `_make_room()`, `_read_controls()`
- `scenes/player/air_meter.gd`: the bubbles

### Before moving on, make sure you understand

- Why the ship's layer *and* its mask change.
- Why going under is an event, but staying under is asked every frame.
- What would happen without `_make_room()`.

---

## Step 31: the first seagull (2026-12-22)

### What was built

- **`Seagull`**: a pilot of the seagull air force, with goggles and a scarf. It circles out of reach, takes aim
  and comes down beak first for 15 damage.
- **`StrikeMark`**: shows on the water where it will strike. White means it is still taking aim, red means the spot is
  fixed. When the ring has closed in, the gull is there.
- **`SeagullFlock`**: sends one gull with every wave from the third on, and calls it off when the last crab is
  sunk.
- **Ways out**: turn away hard, dive, or hide in the shell. Misty's smoke stops it from taking aim.
- **Two sounds**: a cry when it takes aim, and rushing air when it comes down.

### Measured, not guessed

At first the spot was fixed for only 0.7 seconds. Then a test sailed twelve times into each situation:

| Reaction | Hit, fixed for 0.7 s | Hit, fixed for 1.2 s |
|---|---|---|
| sail straight on | 12 of 12 | 12 of 12 |
| slow down | 12 of 12 | 12 of 12 |
| turn away hard | 12 of 12 | 3 of 12 |
| turn away hard, with sail upgrades | 12 of 12 | 0 of 12 |
| dive or hide | 0 of 12 | 0 of 12 |

**Corrected in step 33:** the 3 of 12 was one lucky run. Over six runs, a ship without sail upgrades was hit about
half the time. The spot is now fixed for 1.4 seconds.

The 0.7 column reacts after 0.25 seconds, the 1.2 column after 0.4, which is closer to a person. The mark also became
smaller (radius 24 instead of 40). A heavy ship simply needs time to turn, and no amount of skill would have helped.

### Concepts

- **Pretended height.** The game is flat. The node is the gull's place on the *water*, where the shadow falls. The
  bird is only drawn further up. Because the shadow moves separately from the bird, it looks like flying.
- **Telegraphing.** An attack you can't see coming feels unfair, however weak it is. So the gull announces it:
  a cry, a white mark, a red mark.
- **Aiming ahead.** The mark isn't where the ship is, but where it *will be*:
  `position + velocity * time`. That is also why turning helps: it makes the prediction wrong.
- **Top Level.** A child normally moves along with its parent. With `top_level` on, the mark ignores its parent's
  movement and stays where it is put.
- **One function for changing phases.** Everything that happens when a phase begins is in `_enter()`: its time,
  its sound, whether the mark shows. So no path into a phase can forget something.

### Key files

- `scenes/enemies/seagull.gd`: the phases, `_predict_target()`, `_strike()`
- `scenes/enemies/seagull_visuals.gd`: the `up` line in `_draw()`
- `scenes/enemies/strike_mark.gd`
- `scenes/world/seagull_flock.gd`

### Before moving on, make sure you understand

- Where the gull's node really is while the bird is high up.
- Why sailing straight on gets you hit, and turning doesn't.
- What would happen to the mark without `top_level`.

---

## Step 32: fighting back (2026-12-22)

### What was built

- **Bonk**: a seagull that strikes a closed shell bumps its head, tumbles through the air and lands on the water.
- **Dazed**: it floats there for six seconds with spirals in its eyes and stars around its head. Now
  cannonballs can hit it. It has 20 health, so two ordinary cannonballs are enough.
- **Gold**: a beaten gull drops 15 gold and flies off for good. One that isn't beaten wakes up and attacks again.
- **The crew points it out**: "It's dizzy! Shoot it!" Without a crew, the banner says so.
- **A new sound**: little birds going round a sore head.

### Measured, not guessed

At first the gull landed right beside the ship. That looked right and was useless: a test ship bounced it 42 times and
never once shot it. In the shell, the ship can't steer or fire, but it sails on. When it came out, the gull was
already 320 px behind. Now the gull lands further ahead:

| Lands ahead by | Shot, ordinary ship | Shot, fast ship |
|---|---|---|
| 0 s | 0 of 8 | 0 of 5 |
| 0.6 s | 8 of 8 | 0 of 4 |
| **1.0 s** | 7 of 8 | 4 of 6 |
| 1.4 s | 6 of 8 | 4 of 6 |

The test ship in this table steers and fires when the gull is right abeam. When it fires a little earlier, because
cannonballs keep part of the ship's speed, it gets 20 of 22 at 1.0 s.

### Concepts

- **Risk and reward.** Turning and diving are safe, but earn nothing. Waiting in the path of the gull and
  hiding at the last moment is risky, and pays. A good move gives you a reason to dare it.
- **Reusing components.** `Hurtbox`, `Health`, `HitFlash` and `LootDrop` came from the crabs, unchanged. The gull
  only decides *when* it can be hit.
- **A return value instead of a flag.** `take_hit()` already returned `false` for a blocked hit (step 29).
  `_strike()` passes that on by returning the next phase.
- **An arc from one line.** `4 * t * (1 - t)` is 0 at the start, 1 in the middle and 0 at the end: a throw.
- **Waiting your turn.** A dazed gull that is called off can't leave at once. It remembers the order
  (`_is_called_off`) and follows it when it wakes up.

### Key files

- `scenes/enemies/seagull.gd`: `_strike()`, `_tumble()`, `_find_landing()`, `_on_defeated()`
- `scenes/enemies/seagull.tscn`: the four components
- `scenes/world/main.gd`: `_on_gull_dazed()`

### Before moving on, make sure you understand

- Why the gull can't be hit while it flies, although its `Hurtbox` is always there.
- Why it has to land ahead of the ship and not beside it.
- What `_strike()` returns, and who uses it.

---

## Step 33: seagulls in the waves (2026-12-22)

### What was built

- **More gulls**: one in waves 3 and 4, two in waves 5 and 6, three from wave 7 on.
- **Taking turns**: while one gull attacks, the others circle. The next one starts 1.5 seconds after an attack is over,
  and it is always the one that has waited longest.
- **Elbow room**: the gulls circle the same way round and push each other apart, so two never look like one.
- **On the map**: white wings show gulls that are further away. Close ones aren't drawn, because they hid the ship's arrow.
- **A longer warning**: the spot is now fixed for 1.4 seconds instead of 1.2.

### Measured, not guessed

Three gulls for 90 seconds, against a test ship that reacts after 0.4 seconds:

| | Attacks | Landed less than 1.7 s after another |
|---|---|---|
| everyone attacks when they like | 22 to 24 | 4 to 7 |
| taking turns | 20 to 21 | 0 |

**A mistake found on the way.** In step 31, turning away was measured with a single run: 3 hits in 12. Six runs show that
a ship without sail upgrades was really hit about half the time:

| Spot fixed for | Turning away, no upgrades | Turning away, better sails |
|---|---|---|
| 1.2 s | 35 of 72 | 3 of 72 |
| **1.4 s** | 0 of 72 | 0 of 72 |

**An idea that failed.** A shorter warning for fast ships sounded clever, but they were then hit in 21 of 48 turns. A fast
ship covers more water, but it doesn't turn away any sooner. The idea was thrown out again.

**A limit in the wrong place.** The gull only aimed 480 px ahead, so that the mark stays on the screen. A fast ship simply
outran it, and then the shell trick didn't work either. But the screen is much wider than it is high, so now the limit
(520 px) only counts up and down.

### Concepts

- **Attack tokens.** Many games let only a few enemies attack at a time. The others look dangerous but wait. The fight feels
  full without being unfair.
- **Who decides?** A gull doesn't know the other gulls. The flock does, so the flock decides whose turn it is and calls
  `attack()`. The gull only answers whether it `can_attack()`.
- **Separation.** Every gull gets a push away from its neighbours, stronger the closer they are. Bird flocks, fish
  and crowds in games are built from simple rules like this one.
- **One run is not a measurement.** Wind and chance change every run. Only many runs show what is normal.

### Key files

- `scenes/world/seagull_flock.gd`: `_physics_process()`, `get_gull_count()`, `_find_push()`
- `scenes/enemies/seagull.gd`: `can_attack()`, `attack()`, `_keep_on_screen()`
- `scenes/ui/minimap.gd`: `_draw_gull()`

### Before moving on, make sure you understand

- Why the flock decides who attacks, and not the gulls themselves.
- What `mini(1 + (wave - first_wave) / waves_per_gull, max_gulls)` gives for wave 6.
- Why 3 hits in 12 can be wrong although it was really measured.

---

## Step 34: balance and version 0.5.0 (2026-12-22)

### What was built

- **A price for every dive.** Even the shortest one costs half of the air, and the lungs take 12 seconds to fill instead
  of 8. One long dive still lasts 4 seconds.
- **Seagulls aim along your curve.** They used to aim straight ahead, whatever the helm was doing.
- **Version 0.5.0**: two ways to defend yourself, and an enemy that asks for them.

### Measured, not guessed

The test bot learned to hide, to dive, to turn away from gulls and to shoot dizzy ones. It played with a ship like the
owner's (hull 4, reload 3, sails 3, cannons 4), 12 runs each:

| How it plays | Wave reached | Gold |
|---|---|---|
| v0.4, without gulls | 7.0 | 237 |
| ignores everything new | 6.1 | 184 |
| only hides | 7.2 | 261 |
| only dives, before (3 of 12 stopped after 12 minutes, still afloat) | 10.2 | 453 |
| only dives, now | 8.2 | 317 |
| hides and dives | 8.4 | 363 |

**The dive was far too good.** The bot didn't dive for four seconds. It ducked under every volley for about two
thirds of a second, spent 8% of its time under water and got three waves further. A dive that must last at least a second
didn't help, and a small price (a quarter of the air) hardly did. Half of the air did.

**The gulls could be ignored.** In a fight, ships sail in circles. Hits in 144 attacks on a ship in a circle:

| Reaction | Aim straight ahead | Aim along the curve |
|---|---|---|
| go on in the circle | 1 | 135 |
| let go of the helm | not measured | 15 |
| steer the other way | not measured | 5 |

Turning away from a straight course still works every time (0 of 72).

**Checked, and left alone:** the shell's rest of 8 seconds (5 and 6 made no difference), the gulls' 15 gold, and the
guards. With seven of them, and Patch and Boomer aboard, the bot brought the last castaway home in 6 of 8 runs when it
played well, and in 3 of 8 when it played carelessly. A beginner hardly notices the gulls (wave 3.0 instead of 3.2).

### Concepts

- **Dominant strategy.** If one way of playing beats all the others, the others might as well not be there. That is the
  first thing to look for when balancing, and a bot finds it quickly, because it doesn't care whether it is fun.
- **Price, not ban.** The short dive still works. But it now costs something, so *when* to use it is a decision.
- **Choose what you measure.** Whole runs take long and vary a lot. A fixed test (always wave 6, damage taken per crab
  sunk) gave a clear answer in less than half the time. Whole runs came last, to confirm it.
- **Moving in a circle.** A ship that turns steadily ends up in the direction of *half* the turn. Turn 90 degrees while sailing,
  and you end up 45 degrees to the side of your old course.
- **Test the usual case.** Step 33 tested gulls against ships on a straight course. Almost nobody sails straight
  during a fight.

### Key files

- `scripts/components/dive.gd`: `least_air`, `surface()`
- `scenes/enemies/seagull.gd`: `_predict_target()`
- `scenes/player/old_barnacle.gd`: `get_turn_rate()`

### Before moving on, make sure you understand

- Why a short dive was better than a long one, and what it costs now.
- Why the gull needs the ship's turn rate, and not only its velocity.
- Why "wave reached" is a slow way to compare two versions of the game.

---

## Step 35: going ashore (2026-12-23)

### What was built

- **Crab camps**, a new kind of island, two on every map. Dock at one, and Captain Snap walks over a gangplank to
  the beach. From then on you play Snap: walk to the chest, gather the gold, cross the plank again and sail on.
- **Captain Snap on foot**: walks in eight directions with the sailing keys, with stepping feet and soft footsteps.
- **The sea stands still** during a raid. The ship lies at anchor where nothing can hurt it, and the next wave waits.
  In return, nobody can land while crab ships are near.
- **Palms** are drawn over Snap now, and turn see-through while Snap is under them.
- A camp is a red **X** on the map once it is discovered. Its chest holds 40 to 55 gold, more than any other.
- To dock a second time, a ship has to leave the island's dock zone first. Otherwise a ship at the beach would
  send Snap ashore again and again.

### Concepts

- **Handing over control.** The ship and Snap never read the keys at the same time. While the ship `is_moored`, it ignores
  them, and Snap only exists during a raid. Two nodes that both listen to W would both move.
- **Who decides what.** The camp runs the raid, but knows nothing about waves, camera or HUD. It emits `raid_began` and
  `raid_ended`, and `main.gd` does the rest. This is "call down, signal up" across the whole game.
- **`Input.get_vector()`** turns four actions into one arrow that is never longer than 1. Adding up two directions by hand
  gives an arrow of length 1.41 on the diagonal, so walking diagonally would be 41% faster.
- **Two actions on one key.** W is both `sail_up` and `walk_up`. An action says what the player *means*, so each can get
  another key later without touching the other.
- **A line as a wall.** A `CollisionPolygon2D` with Build Mode *Segments* is only solid along its line. *Solids* would fill
  the island, and Snap would stand inside a wall.
- **New collision layers**: `on_foot` for whoever walks, `barrier` for what stops them. If Snap were on the layer `player`,
  the dock zone would take Snap for a ship.
- **Drawing order.** Nodes further down in the tree are drawn over those above. That is why the palms became a node of
  their own, the last one of the island. `z_index` overrules this: Snap has 1 on the gangplank, to be seen over the ship.
- **The dot product as "roughly this way".** For two arrows of length 1 it is 1 if they point the same way and 0 at a right
  angle. Above 0.5 means less than 60 degrees apart. Snap only goes aboard when walking toward the ship: before that,
  a stroll along the beach past the plank ended the raid.
- **Camera zoom.** The camera follows whichever node is its `target`. For Snap it zooms from 0.85 to 1.5, a little
  every frame, so your eyes can follow.

### Checked

- A raid from docking to sailing on: the shoreline held in all 16 directions, walking speed is 170 px/s straight and diagonally,
  and pausing and giving up work ashore.
- 300 random maps: two camps on each. On 180 of them, the plank was laid from 48 sides of each camp, and always ended on
  dry sand.

### Key files

- `scenes/raid/captain_snap.gd`: `_walk()`, `cross()`
- `scenes/landmarks/crab_camp.gd`: the phases, `visit()`, `_find_landing()`, `_is_snap_heading_aboard()`
- `scenes/world/main.gd`: `_on_raid_began()`, `_on_raid_ended()`
- `scenes/world/game_camera.gd`: `follow()`
- `scenes/world/island_palms.gd`: the see-through palms

### Before moving on, make sure you understand

- What would happen if `_on_raid_ended()` forgot to call `cast_off()`.
- Why Snap is on a layer of its own.
- Why the camp emits a signal instead of moving the camera itself.

---

## Step 36: the cutlass (2026-12-23)

### What was built

- **A cutlass.** Q or E swings it in a wide arc in front of Snap. The next swing comes back from the other side.
- **Crates and barrels** in every crab camp: five crates (one blow, 2 gold each) and two barrels (two blows, 4 gold
  each). They stand somewhere else on every island, but always in the same places on the same island.
- **What a blow feels like**: a whoosh, a trail behind the blade, flying splinters, broken planks on the ground, and the
  blade sticks for a moment when it hits.

### Concepts

- **The phases of an attack.** Wind-up (0.05 s), swing (0.12 s), recovery (0.16 s). Only the swing hurts. A long wind-up warns
  the other side, a long recovery makes a miss expensive. Snap's are short, because the player should feel quick. The
  crabs of the next step will get longer ones.
- **Area for the distance, angle for the direction.** An `Area2D` with a circle finds everything within reach. Whether it is in
  front of Snap, and whether the blade has got there yet, is a comparison of angles.
- **Hit once.** The swing lasts about seven physics frames, and a crate is inside the area in all of them. The list `_struck`
  remembers who has had their share. Without it, a barrel would break at the first blow.
- **Hit pause.** The blade stops for 0.05 s when it hits. You hardly see it, but the blow feels heavy.
- **Input memory (buffering).** Players press the next blow a little too early. The cutlass remembers a press for 0.2 s and
  swings as soon as it can. Without that, the game seems to swallow key presses.
- **Inherited scene.** `barrel.tscn` is `crate.tscn` with a few settings changed: look, shape, health and gold. A change to
  the crate also reaches the barrel. `wood_burst.tscn` is made from the cannonball's `hit_burst.tscn` in the same way.
- **Components pay off.** A crate is a `Hurtbox`, a `Health`, a `HitFlash` and a `LootDrop`, all written for ships. Only
  the cutlass is new.
- **A seed from the shape.** `hash(_shore)` turns the shoreline into a number, and that number is the seed for the crates. The
  same island always gets the same camp, without storing anything.
- **New collision layer** `enemy_on_foot`: what Snap's cutlass can hit. Cannonballs don't look for it.

### Checked

- Hit up to 75 degrees to either side, but not at 100 or behind. Hit with the middle up to 72 px away, but not at 80.
- A bot played whole raids on five maps, smashed everything and got all the gold. It left once in the middle and landed
  again: what was smashed stayed smashed.
- 120 maps: seven crates and barrels in every camp, at least 80 px apart, none in the way of the gangplank.

### Key files

- `scripts/components/cutlass.gd`: the phases, `_strike()`
- `scenes/raid/crate.gd`, `crate.tscn` and `barrel.tscn`
- `scenes/raid/captain_snap.gd`: `_walk()`, `_on_swung()`
- `scenes/landmarks/crab_camp.gd`: `_put_down_supplies()`, `_has_room()`

### Before moving on, make sure you understand

- What would happen to a barrel without the list `_struck`.
- Why the cutlass emits `swung` and `struck` but knows nothing about crates.
- Which settings you would change to turn the cutlass into a slow, heavy hammer.

---

## Step 37: crab sailors and hearts (2026-12-23)

### What was built

- **Crab sailors**, three in every camp. They stand guard, notice Snap ("!"), call the others, come running and strike with
  a cutlass. Three blows beat one. It lands on its back, digs itself into the sand and leaves 3 gold.
- **Hearts.** Captain Snap has three, shown in place of the ship's health while ashore. A hit costs one, throws Snap back, and
  makes Snap blink: for 1.2 seconds, nothing can hurt.
- **Knocked out.** Without hearts, Snap hides in the shell, and the crew hauls the shell back on a rope. The camp's
  treasure is lost, but the run goes on, and so does the gold already collected.
- **Palms** turn see-through for everybody on foot now. A crab could wind up under one unseen before.

### The sailors were harmless at first

Bots raided 12 camps with each version. Hearts left, of 3:

| How it plays | A blow stops the sailor | A sailor that winds up can't be stopped |
|---|---|---|
| hammers the swing key | 2.9 | 1.6 |
| waits, dodges the wind-up, strikes back | not measured | 2.5 |
| dodges too late | not measured | 0.5 (knocked out in 8 of 12) |

With the first version, hammering the key was the best way to play. Snap's arm is longer than the crab's, so every sailor was
stopped before it could strike. Giving them more health changed nothing, because they still never got to strike. The rule was
the problem, not the numbers. On 16 other maps, the final version gave the same picture.

### Concepts

- **Commitment.** Once a sailor has begun its wind-up, it follows through, even when hit. That turns hammering into a
  rhythm: let it begin, get out of the way, strike while it recovers.
- **Telegraphing.** The warning on the sand shows where the blow will land, and fills up while there is still time. An attack
  you can read is fair, even if it is strong.
- **Moments of safety** ("invincibility frames"). After a hit, nothing can hurt Snap for a moment. Without that, three crabs
  standing together would take three hearts at once.
- **Knockback** is a component like `ShellTuck`: it keeps the time and gives a velocity. Its owner decides when to use it.
- **The same part, other numbers.** Snap and the sailors have the same `Cutlass`. Snap's winds up in 0.05 s, a sailor's in
  0.55 s. That one number makes the one feel quick and the other readable.
- **A part used for something new.** `CourseFinder` was made to sail around islands. With a smaller circle and the layer
  `barrier`, it finds the way around crates.
- **Signal up, call down, again.** A sailor that sees Snap emits `saw_target`. It doesn't know the other sailors. The camp
  hears it and calls `call_to_arms()` on each of them.

### Key files

- `scenes/raid/crab_sailor.gd`: the phases, `_on_hit()`, `_run_to()`
- `scenes/raid/captain_snap.gd`: `_on_hit()`, `_on_died()`
- `scripts/components/knockback.gd`
- `scenes/landmarks/crab_camp.gd`: `_post_sailors()`, `_on_snap_knocked_out()`
- `scripts/blade_art.gd`: one drawing for everybody's cutlass

### Before moving on, make sure you understand

- Why more health didn't make the sailors more dangerous.
- What `_on_hit()` in the sailor does differently while `_cutlass.is_swinging()`.
- Why the camp calls the sailors, and not the sailors each other.

---

## Step 38: coconut throwers and Snap's shell (2026-12-23)

### What was built

- **A coconut thrower** in every camp, next to the three sailors. It keeps its distance, lifts a coconut over its head and
  throws it to where Snap is heading. When Snap comes close, it backs off. Two blows beat it, and it leaves 4 gold.
- **Snap's shell** (Space). For 0.9 seconds, nothing gets through, but Snap can't walk or fight. Then it takes 2.5
  seconds before it works again. A badge at the bottom shows when.
- **Coconuts fly back.** One that hits the shell returns to whoever threw it, and beats a thrower at once.
- **Sailors stagger** for a second when their blow glances off the shell.
- **Crates are cover.** They stop coconuts. A thrower walks until it has a clear throw.

### Concepts

- **A base class.** Sailors and throwers see, walk, reel and fall over in the same way. All that moved into `CrabOnFoot`. A
  kind of crab only fills in what is different: `_chase()`, `_fight()`, `_drop_attack()` and so on. The base class decides
  *when* these are called, the kind of crab decides *what* happens.
- **`super()`** calls the base class's version of a function. The sailor's `_ready()` starts with it, or its hurtbox
  would never be connected.
- **Inheritance or components?** Usually components, as with `Knockback` and `Cutlass`. Inheritance fits here because a sailor
  really *is* a crab on foot, and the shared part is the order of the phases, not one ability.
- **Inherited scenes**, as with the barrel: `crab_sailor.tscn` and `coconut_thrower.tscn` only store what differs from
  `crab_on_foot.tscn`.
- **Overriding one function.** `Coconut` is a `Cannonball` with a different `_bounce_off()`.
- **Leading the target.** The thrower aims at where Snap will be when the coconut arrives. `foresight` is 0.5, so only halfway:
  that leaves a way to dodge.
- **The collision mask is a list of enemies.** Thrown, a coconut looks for `on_foot`. After the bounce, it looks for
  `enemy_on_foot`. Changing that one number changes sides.

### What was measured

Bots raided 16 camps each, with three sailors and one thrower. Hearts left, of 3:

| How it plays | Hearts left | Knocked out | Crabs beaten |
|---|---|---|---|
| dodges in time | 2.2 | 0 of 16 | 2.9 |
| dodges in time, and uses the shell | 1.6 | 2 of 16 | 2.2 |
| dodges too late | 0.8 | 8 of 16 | 1.8 |
| dodges too late, and uses the shell | 0.8 | 8 of 16 | 2.7 |
| hammers the key, and uses the shell | 1.3 | 2 of 16 | 3.8 |

(The crabs beaten by the two bots without a shell are averages over 22 camps.)

- **Two throwers with two sailors were too much:** even the bot that dodges in time was knocked out in 4 of 12 camps.
- **The shell doesn't replace dodging.** It helps a slow player beat more crabs, but saves no hearts. A shorter rest (1.5 s)
  changed nothing. Balancing is step 40, and people use a shell more cleverly than bots.
- **A mistake in a bot** made the shell look terrible at first: the bot with the shell also reacted late to sailors. Two
  different bots with exactly the same numbers gave it away.

### Key files

- `scenes/raid/crab_on_foot.gd`: the phases, and the functions each kind overrides
- `scenes/raid/coconut_thrower.gd`: `_chase()`, `_get_aim()`
- `scenes/projectiles/coconut.gd`: `_bounce_off()`
- `scenes/raid/captain_snap.gd`: `_on_tuck_changed()`
- `scripts/components/cutlass.gd`: `deflected`

### Before moving on, make sure you understand

- What would go wrong without `super()` in the sailor's `_ready()`.
- Why a coconut can hurt its thrower after the bounce, but not before.
- Why the thrower aims only halfway to where Snap will be.

---

## Step 39: camps and treasure (2026-12-24)

### What was built

- **Three kinds of camp.** A *fort* has a ring of palisades with two or three gates, a *half wall* is open on one side, and
  *screens* are a few short pieces. The walls follow the shoreline, so no two camps are the same. The same map always has the
  same camps.
- **Huts**, up to two in each camp.
- **Walls matter.** Nobody walks through them, no blade or coconut goes through, and crabs can't see what is behind them. The same is
  true for huts and crates.
- **A chained chest.** It opens once the last crab is beaten. The sign shows how many are left.
- **Crabs find their way** around walls.
- **Bigger camp islands** (360 instead of 310), because walls need room.

### Finding the way

At first, crabs only had the `CourseFinder`, which looks 70 pixels ahead. That is enough for a crate. Behind a long wall, a sailor ran
back and forth forever: each time it turned away from the wall, the straight way looked better again. Many test raids
never ended.

Now two helpers work together:

- The **path finder** knows the whole camp, and leads from corner to corner.
- The **course finder** sees what is right ahead, such as a crate, which could be smashed at any time.

After that, the same raids took 4 to 16 seconds.

### Concepts

- **`NavigationRegion2D`** holds a map of the ground somebody can walk on, made of flat pieces (a *navigation mesh*).
- **`NavigationAgent2D`** belongs to whoever walks. It gets a `target_position`, and `get_next_path_position()` tells the next
  corner on the way.
- **Baking** works out the mesh: the whole beach, minus everything that is built, minus a margin (`agent_radius`), so that crabs don't
  scrape along the walls. It happens once per camp and takes about 5 milliseconds.
- **Global and local.** The path finder thinks about the whole way, the course finder only about the next step. Many games
  combine the two.
- **Rays.** "Is there a wall in between?" is one straight line through the physics world. Eyes, blades and throws all ask it.
- **Order matters when things are placed at random.** At first, huts came before crabs and took their room: some forts had no
  crabs at all, and an open chest. What a camp can't do without comes first now.

### What was measured

150 camps: four crabs in each, and the chest can be reached from every beach. 120 of them have all 7 crates and barrels, the
tightest have 3. Bots raided 9 camps each (the first one 18). Hearts left, of 3:

| How it plays | Hearts left | Knocked out |
|---|---|---|
| dodges in time | 2.0 | 1 of 18 |
| dodges in time, and uses the shell | 2.3 | 1 of 9 |
| hammers the key | 0.7 | 5 of 9 |
| dodges too late | 0.2 | 7 of 9 |
| dodges too late, and uses the shell | 1.1 | 3 of 9 |

Camps are harder now, because nobody can grab the treasure and run. And the shell, which seemed useless in step 38, helps slow
players the most. (Two raids didn't end, because the bot got lost on its way back to the ship. Their hearts aren't counted.)

### A warning that wouldn't go away

Godot warned that a few pieces of the mesh overlap. Baking leaves some corners less than a pixel apart, and Godot can't tell those from an
overlap. A finer grid only made the warning rarer. `_weld()` cures it: it moves every corner to a whole pixel and drops pieces
that have shrunk to a line. 250 camps, no warnings.

### Key files

- `scenes/landmarks/crab_camp.gd`: `_build_palisades()`, `_find_paths()`, `_weld()`, `_on_crab_beaten()`
- `scenes/raid/crab_on_foot.gd`: `_run_to()`, `_is_target_hidden()`
- `scenes/raid/palisade.gd`: a line becomes a wall
- `scripts/components/cutlass.gd`: `_is_behind_something()`

### Before moving on, make sure you understand

- Why looking 70 pixels ahead isn't enough for a long wall.
- Why crates aren't in the navigation mesh.
- Why the crabs are placed before the huts.

---

## Step 40: balance and version 0.6.0 (2026-12-24)

### What was built

- **A small and a big camp** on every map: 2 or 4 sailors, always with one coconut thrower. The chest holds 16 gold for each sailor, so
  32 or 64.
- **The sign counts the crabs** before you land.
- **Version 0.6.0**: raids on foot.

### Measured, not guessed

Bots raided the finished camps, 9 raids each (the one marked * 5). Hearts left, of 3, and how often Snap was knocked out:

| How it plays | Small camp | Big camp |
|---|---|---|
| dodges in time | 2.4, 1 of 5 * | 2.1, never |
| dodges in time, and uses the shell | not measured | 2.0, never |
| hammers the key, and hides from every blow | not measured | 1.3, 1 of 9 |
| dodges too late, and uses the shell | 1.1, 2 of 9 | 0.8, 4 of 9 |
| hammers the key | 0.8, 3 of 9 | 0.0, 9 of 9 |
| dodges too late | 0.4, 6 of 9 | not measured |

- **Beginners get a chance.** With three sailors in every camp, a careless player lost most raids. A good player hardly noticed
  the difference between two sailors and four.
- **No trick beats everything.** Dodging is best, hiding is a good second, and hammering the key never wins a big camp.
- **Gold:** all camps of a map together hold about 155, the chests on other islands 125, the two forts 120.

### An idea that didn't work

First, camps were to get harder with their distance from the start. But camps are nearly always placed far out: only 6 of 150 would have
been easy. The rule sounded right, and only counting showed that it did nothing. Now the first camp of a map is small and the last
one is big, wherever they are.

### Checked, and left alone

- **Retreating.** Whoever goes back aboard and lands again has three fresh hearts, and beaten crabs stay beaten. That costs time,
  and it only works while no crab ships are near. Knowing when to leave is part of being a pirate.
- **A whole journey:** land, retreat, return, open the chest, get knocked out in the big camp, sail home. All the gold arrived.

### Concepts

- **Risk and reward.** A bigger reward should ask for a bigger risk. It becomes a decision only if the player knows both
  *before* choosing. That is what the sign is for.
- **Difficulty is different for everybody.** One number can be unnoticeable for a good player and decide everything for a beginner. So test with
  several kinds of players, not with an average one.
- **Check what a rule does, not only what it says.** Counting 150 camps took a minute.

### Key files

- `scenes/world/archipelago.gd`: `fewest_camp_sailors`, `most_camp_sailors`, `camp_treasure_per_sailor`
- `scenes/landmarks/crab_camp.gd`: `_update_dock_hint()`

### Before moving on, make sure you understand

- Why two camps of different size are more interesting than two equal ones.
- Why making camps harder farther out changed almost nothing.
- Why it matters that the sign shows the crabs before landing.

---

## Step 41: the sea chart (2026-12-24)

### What was built

- **A sea chart in three pieces.** The chest of the big camp holds one, as long as the chart isn't complete. The sign says so before you land.
- **A piece is kept for good the moment you find it.** Sinking afterwards doesn't take it back.
- **The chart in the cove and on the HUD** fills in piece by piece. Missing pieces are shadows with a question mark.
- **The Crab Admiral's island**: with a complete chart, it is on the map of every run, far out, marked with a crown from the start.
  Nobody is home yet: the flagship comes in step 42.

### Concepts

- **A long-term goal.** Gold gives a reason for the next few minutes, upgrades for the next run. The chart gives one for the next
  few runs, and it shows how far away the goal is. Three question marks say "there is more" better than a text could.
- **Extending a save file.** Old saves don't have the new value, so `get_value("chart", "pieces", 0)` names what to use
  instead. The game never has to ask how old a save is. A type check and `clampi()` catch values somebody typed in by hand.
- **Save progress, not consequences.** The file holds only the number of pieces. Whether the chart is complete is worked out
  from it (`is_chart_complete()`), so the two can never disagree.
- **When to save** is a design decision too. Gold is at risk until you are home; a piece isn't. The raid was the challenge, and losing a
  piece to a shipwreck would cost a whole run.
- **`bezier_interpolate()`** gives a point on a curve between two ends, bent by two control points. The dashed route is drawn with it.

### Checked

- A save from version 0.6 loads with all its gold, upgrades and crew, and 0 pieces. Six kinds of wrong values load as a number from 0 to 3.
- 160 maps: always one piece while the chart is incomplete and never one afterwards, the admiral's island exactly when it is complete, with at least
  545 pixels of open water around it.
- Three voyages in a row, a shipwreck right after finding a piece, and a fourth voyage with the island on the map.

### Key files

- `scripts/game_state.gd`: `chart_pieces`, `add_chart_piece()`, `is_chart_complete()`
- `scenes/world/archipelago.gd`: `Kind.ADMIRAL`, `has_chart_piece`
- `scenes/ui/chart_view.gd`: the drawing
- `scenes/landmarks/admirals_island.gd`: a landmark that can't be visited yet

### Before moving on, make sure you understand

- What happens when a save from before this step is loaded.
- Why "is the chart complete" isn't in the save file.
- Why the island appears on the next run and not right away.

---

## Step 42: the flagship (2026-12-24)

### What was built

- **The Royal Pincer**, the Crab Admiral's flagship: with a complete chart it lies at anchor off the admiral's island. Five cannons on each side,
  750 health, slow and heavy.
- **A boss fight.** When it sees you, a horn sounds, its health bar takes the place of the wave counter, and no more waves or seagulls come.
- **Getting away.** More than 1500 pixels from you or 1800 from its anchorage, it turns back. Its crew then mends 4 % of the hull a second, and
  the waves go on.
- **Sinking it** brings 100 gold and a full break before the next wave. The chart stays yours for now: it is used up only by beating the
  admiral, which comes later.

### Concepts

- **A boss from existing parts.** `flagship.tscn` is an *inherited scene* of `crab_ship.tscn`. It keeps every node and changes only the
  numbers: more cannons, more health, a slower motor. `Flagship` extends `CrabShip` and adds only what a small crab never does.
- **A hook for subclasses.** The crab ship's decisions moved into a function of their own, `_give_orders()`. The flagship overrides it: "sailing
  home? Then do that. Otherwise do what every crab does", which is `super(delta)`.
- **A leash.** Without one, the boss would follow you across the map, or you could lure it anywhere. It has two limits: how far it lets you get, and how
  far it goes from home. It takes up a fight again only at 75 % of its leash. That gap (hysteresis) keeps it from changing its mind every frame.
- **Shared resources.** An inherited scene uses the *same* shape resources as its parent. If the flagship made the crabs' lookout circle bigger, it
  would grow for all crabs. So it has shapes of its own.
- **Overriding one detail of a widget.** `BossBar` extends `HealthBar` and replaces three small functions: the text, the color and the badge.
  The draining chip and the shaking come for free.

### Measured, not guessed

Bots fought it, with a limit of 150 seconds. With 900 health the wins took too long, so it got 750:

| How it plays | Upgrades at level 4 | Upgrades at level 2 |
|---|---|---|
| circles and fires | 5 of 6, 67 s, 73 of 180 health left | not measured with 750 |
| circles, aims badly | 6 of 6, 58 s, 81 left | not measured |
| also hides in the shell | 5 of 6, 106 s, 119 left | 4 of 6, 123 s, 75 of 140 left |

With 900 health and no upgrades, the bots won none of 4 fights: this boss is for a ship that has been to the shipwright. Bots don't use the crew or dive,
so a player has a bit more in hand. The next step adds tricks, and step 46 sets the final numbers.

### A test that was wrong

At first no bot ever fired a shot. The test had dropped it on a neighbouring island. When a result looks impossible, check the test
before the game.

### Key files

- `scenes/enemies/flagship.gd`: `_give_orders()`, `_has_got_away()`, `_mend()`
- `scenes/enemies/flagship.tscn`: the numbers
- `scenes/world/main.gd`: `_post_flagship()` and the three `_on_...` functions of the fight
- `scenes/ui/boss_bar.gd`

### Before moving on, make sure you understand

- What `super(delta)` does in the flagship's `_give_orders()`.
- Why the flagship needs collision shapes of its own.
- Why the waves stop during the fight, and why they go on when you flee.

---

## Step 43: the flagship's tricks (2026-12-24)

### What was built

- **Moods.** The flagship starts CALM. Below 67 % of its health it is ANGRY, below 34 % FURIOUS. Two notches in its health bar show where. If its crew
  mends the hull, it calms down again.
- **A mortar** (from ANGRY on). It lobs three shots over everything, islands included. Red circles show where they will land, 2.4 seconds later.
- **Escorts** (once, when FURIOUS): two crab ships come to help, and the mortar fires five shots.
- **Smoke and flames** on its deck show its mood as well.
- Its cannonballs do 6 damage now instead of 8.

### Concepts

- **Boss phases.** A boss that does the same thing from start to end gets boring when you have understood it. Every phase adds one new
  thing, and the old ones stay: first broadsides, then broadsides and circles, then helpers too.
- **A readable attack** answers three questions before it hurts: *what* is coming (whistle, falling balls), *where* (circles) and *when* (the ring closing in). Then a hit
  feels like your own mistake. Red already meant "get out of here" with the seagulls, so the mortar uses the same mark.
- **Extracting shared code.** The seagull knew how to look ahead along a curve, and how to find who is inside a circle. The mortar needs both. Instead of
  copying, they moved to `Foresight.get_way()` and `Hurtbox.find_at()`, and the gull uses them there, too.
- **`static func`** belongs to the class and not to one object: `Foresight.get_way(...)` works without making a `Foresight` first.
- **The effect lies where it lands.** A `MortarShot` never moves. Its node sits on the landing spot, and only the drawing of the ball flies in. So
  there is no collision on the way that would have to be ignored.

### Measured, not guessed

24 ships at a time were bombarded and all did the same thing. How many were hit, with a slow ship (no upgrades):

| Reaction | 1.8 s in the air | 2.4 s in the air |
|---|---|---|
| nothing | 24 | 24 (measured with a slightly faster ship) |
| lowers the sails | 24 | 24 (the same) |
| turns hard after 0.4 s | 24 | 0 |
| turns hard after 0.9 s | 24 | 10 |
| shell or dive in time | 0 | not measured |

With 1.8 seconds, a ship without upgrades had no chance to steer clear, however quick the player. That is why it is 2.4.

Whole fights, eight for each, upgrades at level 4, at most 150 seconds:

| How it plays | Wins |
|---|---|
| ignores the circles | 1 |
| steers out of them | 3 |
| also uses the shell | 5, and the other 3 ran out of time, none sank |

With upgrades at level 2, the bots won 1 of 8. They don't use the crew or dive. Step 46 sets the final numbers.

### Key files

- `scripts/components/mortar.gd`: `bombard()`
- `scenes/projectiles/mortar_shot.gd`: `_strike()`
- `scenes/enemies/flagship.gd`: `_on_damaged()`, `_set_mood()`
- `scripts/foresight.gd`

### Before moving on, make sure you understand

- Why an attack has to show where *and* when.
- Why the first shot is aimed at where you will be, not at where you are.
- What would go wrong if the gull and the mortar each had their own copy of the look-ahead code.

---

## Step 44: the duel (2026-12-24)

### What was built

- **The flagship doesn't sink any more.** When it is beaten, it limps to the admiral's island, burning, and runs aground. The wreck stays there.
- **The Crab Admiral on foot**, in the arena in front of the throne, with a health bar like the flagship's. Blows glance off that shell, except while the
  admiral is dizzy.
- **Three attacks.** Blows (hide, or keep out of reach), a charge along a red lane (step aside) and bombs (keep moving). With half of the health
  gone, there are two charges in a row and five bombs instead of three.
- **The sign gives advice**: the right answer to the attack that is coming.
- **Losing costs little.** The crew hauls Snap back, the admiral recovers, and you can land again in the same run. The flagship stays beaten.
- Winning brings gold and a message for now. The proper ending comes in step 45.

### Concepts

- **Attack patterns.** An attack pattern is always the same little story: a *warning*, the *attack*, and an *opening* in which the boss can be hurt. The player learns
  the story, not a reaction. The opening here has to be earned: only the right answer makes the admiral dizzy.
- **Every attack asks a different question.** If one answer worked for all three, there would be only one attack in three costumes.
- **A template in the base class.** `RaidSite` knows how every raid goes: gangplank, landing, walking back, the rope. At certain points it calls empty
  functions such as `_furnish()`, `_on_ashore()` and `_on_lost()`. The camp and the admiral's island fill in only those. The camp lost 180
  lines, and nobody had to write the landing twice.
- **Refactor first, then build.** Moving the code was a commit of its own, without anything new in it. The old and the new version played the same raid, and
  their outputs were the same line for line. So any mistake after that had to come from the new code.
- **A ray query** follows a line through the world and tells what it hits first. The red lane uses one to end at the wall instead of going through it.
- **Reusing with other numbers.** The admiral's bombs are the flagship's `Mortar`: smaller, faster, and with a mask that finds those on foot.

### Measured, not guessed

Bots fought eight duels each:

| How it plays | Wins | Hearts left of 3 |
|---|---|---|
| hammers the key | 0 | 0 |
| runs from the blows, reacts after 0.25 s | 8 | 2.4 |
| runs from the blows, reacts after 0.45 s | 2 | 0.2 |
| hides from the blows, reacts after 0.25 s | 8 | 2.9 |
| hides from the blows, reacts after 0.7 s | 8 | 2.4 |

So hiding is the safe answer, and running is for quick players. A won duel takes 30 to 40 seconds. The bombs hit
the bot that hammers the key most often: it never looks where it is going.

The bots also found two mistakes:

- **The opening that was none.** Whoever ran from the blows was 300 pixels away when the admiral got tired, too far to use it. Now
  the admiral follows between the blows and needs longer to catch its breath.
- **Leaving by accident.** One bot dodged onto the gangplank and was back aboard in the middle of the duel. Now the crew pulls the plank in until
  the duel is decided.

24 flagships were beaten on different maps, up to 1480 pixels from their anchorage. All of them reached the admiral's shore, in 2 to 27 seconds.

### Key files

- `scenes/raid/crab_admiral.gd`: `_begin_attack()`, `_charge()`, `_get_dizzy()`, `_enter()`
- `scenes/landmarks/raid_site.gd`: the empty functions in the middle
- `scenes/landmarks/admirals_island.gd`
- `scenes/enemies/flagship.gd`: `_limp_ashore()`

### Before moving on, make sure you understand

- The three parts of an attack pattern, and what happens to a fight if one is missing.
- When `RaidSite` calls `_on_ashore()`, and whose version of it runs.
- Why the admiral's shell is switched on and off in `_enter()` and not in every attack.

---

## Step 45: harder opponents (2026-12-24)

The playtest said: too easy, and the opponents' attacks never land. So this step came before the victory, which moves to step 46.

### What was built

- **Fame.** For every five upgrade levels, the waves start one wave later. With all 20 levels, the first wave is wave 5. The flagship gets
  2.5 % more health and damage per level.
- **Tougher waves.** From wave 4 on, every wave adds 15 % health and 8 % damage (before: from wave 5 on, 10 % health and no damage).
- **The ram** (from wave 4 on): no cannons, but a rush along a red lane.
- **The bomb ketch** (from wave 5 on): keeps its distance and uses the `Mortar`.
- **Ashore:** sailors are faster, turn with Snap during the first half of the wind-up, and no two wind-ups take equally long. The small camp has
  three sailors instead of two.
- **The admiral** has a fourth attack, the spin, aims ahead when charging, and has 15 health instead of 12.
- **A mistake is gone:** when a cannonball made the flagship call for help, Godot reported errors. New ships can't join the physics
  in the middle of a hit, so `call_deferred()` lets them wait until the end of the frame.

### Concepts

- **Find out why before you change anything.** My first guess was bad aim. Measuring said no: about 9 of 10 cannonballs hit a ship that doesn't dodge. The real reasons:
  a crab was sunk after about one and a half shots, one hit took 3 % of the health, and waves 1 to 4 did almost no damage to a ship with all upgrades.
- **Balance against the player you have.** The flagship was measured with upgrades at level 4. With level 5, a bot that ignored every attack won in 22 seconds
  once, and in 46 the other time.
- **Difficulty that grows with the player.** Making enemies stronger for every upgrade would make upgrades worthless. Skipping the easy waves doesn't:
  wave 5 is the same wave 5 for everybody, and a better ship still does better in it.
- **Different questions, not only bigger numbers.** The ram asks for patience (turn too early and it follows), the ketch for moving, the spin for running
  away when you would like to hide.
- **Two-part warnings.** The lane follows, then it locks. The pale and the bright lane show the difference, so the player can learn it.

### Measured, not guessed

One ram against one ship, 14 tries each. How often it hit:

| Reaction | slow ship | all upgrades |
|---|---|---|
| sails straight on | 10 of 13 | 3 of 11 (it outruns the ram) |
| turns at once | 10 of 12 | 9 of 11 |
| turns once the lane is locked | 5 of 14 | 4 of 12 |
| hides in the shell | not measured | 0 of 5 (with earlier numbers) |

A bot at sea with all upgrades that dodges and hides, but has no crew and never dives: the first four waves used to do nothing to it, and it sank in wave 9 (one run).
Now the very first wave costs it 6 to 105 of its 200 health, and it sinks in wave 6 or 7. A bot without upgrades reaches wave 4, as before.

The flagship against all upgrades, at most 150 seconds: circling without dodging won 2 of 2 before and 0 of 3 now. Dodging and hiding wins 3 of 4.

The duel, eight each:

| How it plays | Before | Now |
|---|---|---|
| hammers the key | 0 | 0 |
| hides from the blows, reacts after 0.25 s | 8 | 7, with 1.9 of 3 hearts left |
| hides from the blows, reacts after 0.45 s | not measured | 5 |
| hides from the blows, reacts after 0.7 s | 8 | 0 |

### Key files

- `scenes/enemies/ram_crab.gd`: `_aim()`, `_rush()`
- `scenes/enemies/bomb_ketch.gd`
- `scenes/world/wave_spawner.gd`: `_pick_ships()`, `_toughen()`
- `scenes/raid/crab_admiral.gd`: `_spin()`
- `scenes/world/main.gd`: the group "Fame"

### Before moving on, make sure you understand

- Why the waves start later instead of every crab getting stronger with every upgrade.
- What `follow_share` does, and why turning at once is the wrong answer to a ram.
- What `call_deferred()` waits for.

---

## Step 46: victory and Snap's upgrades (2026-12-24)

### What was built

- **The crown.** When the admiral falls, the crown flies in an arc onto Snap's hat, with a fanfare. It is saved in that very moment, so not
  even a shipwreck on the way home takes it back.
- **A quiet way home.** The crab navy gives up: no more waves on this voyage (`WaveSpawner.give_up()`).
- **The ending.** Whoever comes home after a victory sees "Victory!" with fireworks and the crowns won so far.
- **The trophy** stands in the cove. Every further crown adds a star.
- **The Captain tab** in the shop: a fourth heart (250 gold) and a sharper cutlass (350 gold). It is there from the start, but locked until the first
  victory, so that everybody can see what the fight is good for.
- **The rematch.** The chart is used up, and three new pieces lead to the next admiral, who has 9 more health for every crown and gets furious
  earlier. The flagship gets 3 % more health and damage. After the third crown, it gets no harder.

### Concepts

- **An ending needs a moment, a reward and a way on.** The moment is the crown in the air. The reward is what you can only get here. The way on is the rematch, for
  those who don't want to stop.
- **Save the big things at once.** The gold of a run is only safe at home, and that is exciting. Losing the crown to a stray cannonball would only be
  sad.
- **A parabola** is what every throw looks like: `height * 4 * share * (1 - share)` is 0 at the start and at the end, and `height` in the
  middle. The node itself runs along the ground, and only the drawing goes up.
- **Data instead of new code.** The two upgrades are only two more `.tres` files. The one new thing about them is a number, `crowns_needed`, and the shop
  needs no `if` with a name in it.
- **A dictionary instead of a chain of `if`s.** Each tab belongs to a list, and `toggled` already says "on" or "off", which is just what
  `set_visible()` wants to hear.

### Measured, not guessed

The first numbers for the rematch (5 more health per crown) looked fine, until the bot got Snap's new upgrades as well: then even the hardest rematch
was won 7 times out of 8 by a player with normal reactions, while the first duel is won 5 times. An enemy has to be measured against what the
player has *by then*. Eight duels each, always hiding from the blows:

| Duel | Upgrades for Snap | reacts after 0.25 s | reacts after 0.45 s |
|---|---|---|---|
| First admiral | not for sale yet | 7 | 5 |
| First rematch | none bought | 6 | not measured |
| First rematch | both | not measured | 7 |
| Hardest rematch | both | 7 | 5 |

The flagship is the other way round: by then there is nothing left to buy for the ship. With 5 % more per crown, a bot with all upgrades won 0 of 3 against the
hardest one, with 3 % it is 4 of 6. That bot has no crew and never dives.

### Key files

- `scenes/raid/flying_crown.gd`: the arc
- `scripts/game_state.gd`: `win_crown()`, `is_unlocked()`
- `scenes/world/main.gd`: `_on_duel_won()`, the group "The Crab Admiral"
- `scenes/ui/fireworks.gd`, `scenes/ui/game_over_screen.gd`: `show_victory()`
- `scenes/cove/home_cove.gd`: the tabs
- `data/upgrades/hearts.tres`, `data/upgrades/cutlass.tres`

### Before moving on, make sure you understand

- Why the crown is saved in the duel, but the gold only at home.
- How the crown can fly up although its node never leaves the ground.
- Why an upgrade that isn't for sale yet is shown all the same.

---

## Step 47: balance and version 0.7.0 (2026-12-24)

The playtest said: better, but still kind of easy. And near the water, the admiral's charge makes the admiral dizzy at once.

### What was built

- **No more charges into the water.** The admiral only charges with a run-up of at least 230 pixels ahead, and chooses another attack otherwise. A charge that ends
  sooner all the same makes nobody dizzy.
- **Crowns count as fame.** With every crown (up to three), the waves start one wave later. Every camp gets two more sailors per crown, at most
  four, and their chests grow with them.
- **The waves start later for good ships:** one wave for every four upgrade levels instead of five. With all 20 levels, that is wave 6, and with a crown wave 7.
- **A gentler climb for the rematches:** 6 more health per crown instead of 9, and 10 % more fury instead of 15.
- **Version 0.7.0**: the Crab Admiral.

### Measured, not guessed

**The hole in the duel.** Near the water, a charge lasted 0.07 seconds and then left the admiral dizzy, 52 times out of 52. A bot that simply stood at the water won 7 of 8
duels. Now it wins 1 of 8, and a bot that plays the way the duel was meant to be played wins 6 of 8.

**The rematches.** With the hole closed, the numbers of step 46 were too hard: 1 of 8 against the third rematch. Now, with both upgrades for Snap and quick reactions:

| Duel | Won, of 8 |
|---|---|
| First admiral, no upgrades | 6 |
| Second rematch | 6 |
| Third rematch | 3 |

The first rematch was only measured with normal reactions (0.45 s) in the end: 6 of 8.

**Raids on the big camp** by a bot that dodges, with both upgrades. With one more sailor it kept 3.2 of 4 hearts on average, which is no danger at all. With two more it
keeps 2.5, and with four more 2.4, and is knocked out once in ten raids.

**At sea**, the bots now have Patch and Gale aboard. (They were meant to dive as well, but didn't: see step 52.) With all upgrades and one crown, the first wave costs such a bot
20 to 118 of its 200 health, and it sinks in wave 8 or 9. A bot without upgrades still sinks in wave 3 or 4.

### Concepts

- **"Too easy" can be a hole.** Bigger numbers would have made the duel harder for everybody except for those who had found the trick. So
  first look for the trick, then turn the knobs.
- **An attack needs a condition, not only a cooldown.** "Is there room for it?" is one line, and it makes an opponent look as if it could think.
- **A fix moves the balance.** The free wins were hidden in all earlier measurements. After closing the hole, everything built on it had to be measured
  again.
- **Let the best players pay for it.** Everything new depends on crowns or upgrades, so beginners notice nothing.
- **Bots should play like people.** Mine had no crew and never dived, because that was easier to write.

### Key files

- `scenes/raid/crab_admiral.gd`: `shortest_charge`, `_get_room()`, `_chase()`, `_end_rush()`
- `scenes/world/main.gd`: the group "Fame"
- `scenes/world/archipelago.gd`: `extra_camp_sailors`

### Before moving on, make sure you understand

- Why the charge is checked twice: before it begins and when it ends.
- Why a camp has an upper limit of extra sailors, although the island has room.
- How you would find out whether another attack has a hole like this one.

---

## Step 48: finds (2026-12-24)

The first step of v0.8. Until now, every voyage of a ship with all upgrades was the same ship. Now each one can become a different ship.

### What was built

- **A choice after every wave.** The game pauses and shows three cards; you take one. A destroyed fort gives one too when you take its
  treasure, and so does the chest of the big camp, once Snap is back aboard.
- **Seven finds:** extra cannon, black powder, long barrels, spare planks, clean belly, whale lungs and polished shell. Each can be taken twice.
- **They last for one voyage.** Finds are never saved. The upgrades from the cove stay the lasting progress.
- **The ship shows it:** extra cannons really stand on deck, and small pictures on the left list what you have.
- **Tougher later waves:** every wave beaten on this voyage adds 8 % health and 5 % damage to the crabs of the next ones. It only counts from wave 4 on, so
  the first waves of a beginner are as before.

### Measured

Bots, which only get finds from waves. "Everything" is all upgrades, one crown, Patch and Gale.

| Ship | Finds | Sinks in wave, on average | Ships sunk |
|---|---|---|---|
| No upgrades | none (as before) | 3.8 | 6.5 |
| No upgrades | from waves | 4.2 | 7.8 |
| Everything | none (as before) | 8.3 | 12.0 |
| Everything | from waves | 8.5 | 14.5 |
| Everything | from waves, and two more from the start | 8.7 | 17.7 |

So finds carry a ship a little farther. Always taking cannon finds (wave 8.0) or always shell and dive (8.2) was no better than taking what comes. These
are six voyages per row, and four for the last two numbers: enough to see a big mistake, not a small one. Step 53 measures more.

### Concepts

- **An effect as data.** `Find` is the base class with title and picture, `ShipFind` adds numbers and one `apply()`. Six new finds would be six new
  files and no code. A find that does something new gets a script of its own that overrides `apply()`.
- **A resource is shared.** Everybody who loads `extra_cannon.tres` gets the same object. So a find must never remember anything about this voyage
  in itself. That is what the `Haul` node is for.
- **State that dies with the scene.** `Haul` lives in the sea scene. A new voyage loads the scene anew, so nothing has to be cleaned up.
- **Pausing for a decision.** `get_tree().paused` stops everything except nodes with Process Mode Always, like the pause menu in v0.1.
- **Protection against the player's own fingers.** Space hides in the shell and also presses buttons. For the first 0.6 seconds the cards don't
  react, so nobody chooses by accident in the heat of a fight.
- **`shuffle()` and `slice()`.** Three different random cards: shuffle all that are allowed, and take the first three. No "is it a double?" loop.
- **A counter instead of a yes or no.** Two finds at almost the same moment are two choices. With a `bool`, the second would be lost.

### Key files

- `scripts/find.gd`, `scripts/ship_find.gd`, `data/finds/`
- `scripts/components/haul.gd`
- `scenes/ui/find_screen.gd`, `scenes/ui/find_card.gd`
- `scenes/world/main.gd`: `_on_find_found()`, `_offer_find()`, `_on_find_chosen()`
- `scenes/player/old_barnacle.gd`: `add_cannons()`, `scale_cannons()`, `reinforce()`

### Before moving on, make sure you understand

- Why the find doesn't know how often you took it, and who does.
- Why the find screen has Process Mode Always and `main.gd` doesn't.
- What would happen with `if` instead of a counter when a wave ends while you are at a fort.

---

## Step 49: special shots (2026-12-24)

### What was built

- **Three finds that change what the cannons fire:** chain shot (20 % more damage, and ships sail and turn at half speed for 3 seconds), grapeshot
  (three small balls per cannon, strong up close) and fire shot (ships and forts burn for 4 seconds).
- **One kind per voyage.** With one aboard, the other two don't turn up any more. A second one of the same kind makes it stronger.
- **Chains and flames** can be seen on whoever was hit, and each has a sound of its own. A ram in chains charges slower, the flagship shrugs off half of
  the chains, and nothing sticks to a shell.
- **Also fixed:** about one map in 240 gave a warning about the paths in a crab camp.

### Measured

Bots with everything (all upgrades, a crown, Patch and Gale). Each started with the shot named here and took what came afterwards.

| Shot | Voyages | Sinks in wave, on average | Ships sunk |
|---|---|---|---|
| Ordinary balls only | 14 | 8.4 | 13.1 |
| Fire shot | 6 | 8.7 | 16.3 |
| Grapeshot, fighting closer | 6 | 8.7 | 18.0 |
| Chain shot, only slowing | 14 | 8.1 | 10.9 |
| Chain shot, also 20 % harder | 8 | 8.9 | 17.9 |
| Random finds, the normal game | 6 | 8.3 | 12.7 |

The first chain shot was worse than none: a bot doesn't use the time that a slowed crab gives it. A person can, but a find that only helps experts
is a trap for everybody else. So it hits harder as well.

### Concepts

- **One scene, many behaviours.** There is still one cannonball. What makes it special is a `Shot`, a file with numbers. Without one (`null`) it is an ordinary
  ball. Three scenes would have meant three copies of flying, bouncing and splashing.
- **Effects that last** need somebody who counts the seconds. The ball can't, because it is gone after the hit. So that is the job of `StatusEffects`, a component on the
  target.
- **Refresh instead of adding up.** Another hit starts the time anew, but two fires don't burn twice as hot. Otherwise nine small balls or a quick reload
  would soon beat everything else.
- **Fractions of whole numbers.** Health is a whole number, and a fire takes 2.6 per second. `_burn_owed` collects the fractions until there is a whole point to take.
- **`find()` and -1.** `shots.find(ship.get_shot()) + 1` gives the next stronger shot. For a ship without one, `find()` says -1, and -1 + 1 is the first.
- **Interpolating damage.** `lerpf(near, far, progress)` turns two numbers into everything in between.
- **A wrong guess is no fix.** The path warning looked like triangles without any area. The test said the warning was still there. Only a list of the colliding edges showed the
  real cause: a piece 112 pixels long and 0.2 wide.

### Key files

- `scripts/shot.gd`, `data/shots/`, `scripts/shot_find.gd`
- `scripts/components/cannon_battery.gd`: `_shoot_cannon()`
- `scenes/projectiles/cannonball.gd`: `_on_area_entered()`
- `scenes/effects/status_effects.gd`
- `scripts/components/haul.gd`: `_is_ruled_out()`
- `scenes/landmarks/raid_site.gd`: `_weld()`, `_get_width()`

### Before moving on, make sure you understand

- Why the target keeps the time and not the cannonball.
- What would happen with grapeshot if every ball's fire added up.
- How you would add an ice shot, and whether it needs new code.

---

## Step 50: finds that work together (2026-12-24)

### What was built

- **Four tricks**, finds that bring a new rule instead of better numbers: mirror shell, big splash, ambush and powder keg. Each can be found once per voyage.
- **They work together** with the other finds. A mirror shell with fire shot throws back burning cannonballs. A powder keg with fire shot sets the neighbours on
  fire, and if one of them sinks, it blows up as well. Black powder makes all of it stronger. The small print on the cards gives a hint.
- **The pause menu** lists everything found on this voyage. Up to five kinds come with their description, more only with their names.

### Measured

Bots with everything (all upgrades, a crown, Patch and Gale), six voyages per row. Each started with these finds and took what came afterwards.

| Finds from the start | Sinks in wave, on average | Ships sunk |
|---|---|---|
| none, and only ordinary balls | 8.4 | 13.1 |
| Mirror shell | 8.7 | 14.8 |
| Big splash (corrected in step 52) | 9.2 | 21.3 |
| Powder keg | 8.7 | 18.3 |
| Ambush | 9.0 | 19.3 |
| Powder keg, fire shot, mirror shell | 9.8 | 26.2 |
| Mirror shell, polished shell twice | 9.3 | 22.0 |
| Big splash, ambush, whale lungs twice (corrected in step 52) | 9.5 | 29.0 |
| Random finds, the normal game | 8.5 | 14.2 |

(The first row is from step 49, with 14 voyages.) Three finds that fit together did best, and are still no ticket to victory. Six voyages are few, so small differences between the rows mean little.
The bots of the other rows didn't dive, because of a mistake that was only found in step 52.

### Concepts

- **A component plugged in during the game.** So far, components were put on the ship in the editor. A trick is a small scene that a find adds with `add_child()` in the
  middle of a voyage. It is gone together with the ship.
- **Combinations nobody has programmed.** There is no line that says "mirror shell plus fire". The mirror shell uses whatever the cannons are loaded with, and the powder keg does too.
  Tricks that share the same parts work together by themselves.
- **Keeping it under control.** What could explode has a limit: every trick only once, damage as a share of a cannonball, and flames that don't add up.
- **A fuse** makes a chain reaction visible: 0.4 seconds from one bang to the next. It also makes it safe, because the ships don't all sink inside the same
  function call.
- **`super` isn't the only way to share.** `Blast` knows nothing of splashes or kegs. Whoever makes it hands over its damage, its shot and what it looks like.
- **A signal can grow.** `sunk` now says where. Whoever doesn't care uses `unbind(1)`, which drops the last argument.

### Key files

- `scripts/trick_find.gd`, `scenes/tricks/ship_trick.gd` and the four tricks beside it
- `scenes/effects/blast.gd`
- `scenes/projectiles/cannonball.gd`: `_fly_back()`
- `scenes/player/old_barnacle.gd`: `learn()`
- `scenes/ui/pause_menu.gd`: `_list_finds()`, `scenes/ui/find_row.gd`

### Before moving on, make sure you understand

- Why the ship has a function `learn()` but doesn't know a single trick.
- Where you would look if the powder keg should also throw gold farther.
- Why the mirror shell gets better with black powder, although neither file mentions the other.

## Step 51: frog pirates (2026-12-24)

### What was built

- **The frog pirate**: a quick purple frog with a red bandana and a chest on its back. It has no cannons and doesn't care about waves. It wants gold.
- **It steals**: first the coins that float around. If there are none, it comes alongside and snatches a quarter of the gold at risk. The gold that is
  already safe is never touched, and a closed shell or a dive protects the rest as well.
- **It leaps** over cannonballs, and nothing hits it up there. Then it has to rest for 3.5 seconds.
- **It flees** when its purse is full, after it has snatched, or after 28 seconds. The more it carries, the slower it is. Sunk, it drops everything.
- One comes in every wave from wave 3 on, two from wave 9 on, always after the first crab of the wave has sunk. The minimap shows it in purple.

### Measured

Bots, average of the waves they sink in. They shoot at whatever is closest and never chase a frog on purpose.

| | Without frogs | With frogs |
|---|---|---|
| All upgrades, a crown, two crew members (18 voyages each) | 8.3 | 8.1 |
| No upgrades (6 and 12 voyages) | 4.5 | 4.2 |

- The first version sent a second frog from wave 7 on. The bots sank in wave 7.8 on average, so the second one now waits until wave 9.
- Of 36 frogs, 15 were sunk and 13 got away in the voyages with all upgrades. Without upgrades it was 5 and 10 of 21. The rest were still around when the ship sank.
- Frogs have less health than planned (30 instead of 40), so that one clean broadside sinks an early one.
- Six voyages gave 8.3 once and 7.8 another time for nearly the same game. That is why the numbers above come from 18.

### Concepts

- **An enemy with a goal of its own.** Everybody else wants to sink Old Barnacle. The frog would come if the ship weren't there at all, as long as there is gold. The player has to
  decide: the crabs that shoot, or the thief that leaves?
- **Reusing by overriding one function.** The frog is an inherited scene of the crab ship. Sailing, health, flames, chains and sinking are all there already. Only
  `_give_orders()` is new: what does it want right now?
- **Predicting a near miss.** The frog doesn't leap at every ball. It works out how close the ball will come at the nearest point of its path, and only leaps if that is too close.
- **A strength needs a weakness you can see.** The leap alone would be unfair. The rest after it makes it a question of timing.
- **Who knows what.** The frog doesn't know how much gold there is. It only reports `alongside`, and the main scene, which does the counting, answers with `snatch(amount)`.
- **Landing safely.** In the air the frog isn't solid. If it comes down on a ship, it becomes solid only once there is room, because two solid bodies in one spot
  jump apart.

### Key files

- `scenes/enemies/frog_raider.gd`: `_give_orders()`, `_look_for_gold()`, `_is_in_danger()`, `_leap()`, `_try_to_land()`
- `scenes/enemies/frog_raider_visuals.gd`: the shadow stays on the water while the frog goes up
- `scenes/world/wave_spawner.gd`: `get_frog_count()`, `_send_frog()`
- `scenes/world/main.gd`: `_on_frog_alongside()`, `_bank_gold()`

### Before moving on, make sure you understand

- Why a wave can be over while a frog is still around.
- Why the frog asks for gold with a signal instead of taking it out of `main.gd` itself.
- What would happen if the frog could leap again right after landing.

## Step 52: the frog captain (2026-12-24)

### What was built

- **Captain Longleap**, a golden frog with a captain's hat and cannons, turns up after a wave, at most once per voyage: in 45% of the breaks, and never before wave 3 is
  beaten. The next wave waits until it is settled.
- **The captain fights with a find**: fire shot, chain shot, grapeshot, big splash or an extra cannon, whichever the player still has a use for. A bubble above
  the captain and the badge in the boss bar show it. Sink the captain, and the find is yours. After 75 seconds the captain leaves with it.
- **The pounce**: a mark follows the ship, turns red and stays, and 1.75 seconds later the captain lands there. In the shell, nothing happens to you and the captain is dizzy
  for 3.5 seconds. A chain spoils the pounce.
- **Special shots now work on Old Barnacle**, too: fire goes on burning, and chains slow the ship down. A dive gets rid of both.

### Measured

Bots, 12 voyages per row, all with a visit by the captain. "Cost" is the health lost during the duel, after what the crew repaired meanwhile.

| | Sinks in wave | Captain beaten | Takes | Costs |
|---|---|---|---|---|
| All upgrades, a crown, two crew members | 8.3 | 10 of 11 | 28 s | 17 of 200 |
| The same without the captain | 8.2 | | | |
| No upgrades | 4.3 | 7 of 9 | 41 s | 34 of 100 |

The captain started with 130 health and lost every time after 21 seconds on average. It has 180 now, and hits harder.

**A mistake in my earlier measurements.** Since step 47 the bots were supposed to dive, and the devlog said they did. They didn't. They set the key to "pressed" without sending a key event, and
the ship listens for the event. A test of this step failed for a similar reason, and a counter then showed 0 dives per voyage. With real dives (about 8 per voyage) the normal game hardly
changes, but the splash finds were much stronger than step 50 said. Both rows there are corrected. The combination of big splash, ambush and whale lungs is one to
look at in step 53.

### Concepts

- **An enemy that uses the player's tools.** The captain's cannons are the same `CannonBattery` as yours, so a find can work in them. `Find.apply()` puts it to use on your ship,
  `Find.arm()` in the cannons of a rival.
- **Hand over only what is needed.** At first `arm()` got the whole captain. Then the find knew the captain and the captain knew the find, and Godot could never let go of
  either: 29 resources were left over at every exit. A find only needs the cannons, so now it only gets those.
- **Small functions are places to change something.** The captain extends the frog. For that, the frog's one long decision was split into `_follow_plan()`,
  `_has_had_enough()` and `_jump()`, and the captain replaces just what is different.
- **One breath for two moves.** Dodging and pouncing share the same rest. So the strongest attack is also the best moment to strike back.
- **Clean up in one place.** The duel can end in different ways: sunk, gone, or driven away by the flagship. All of them go through `_end_duel_at_sea()`, which does nothing the second time.
- **Check whether the test does what you think.** The bots' results looked sensible for five steps. Only counting the dives showed that there were none.

### Key files

- `scenes/enemies/frog_captain.gd`: `_follow_plan()`, `_crouch()`, `_come_down()`
- `scenes/world/main.gd`: `_send_rival()`, `_on_rival_sunk()`, `_end_duel_at_sea()`, `_offer_find()`
- `scripts/find.gd` and `scripts/shot_find.gd`: `arm()`
- `scenes/player/old_barnacle.gd`: the `StatusEffects`

### Before moving on, make sure you understand

- Why the captain needs no code of its own to shoot burning cannonballs.
- Why the prize can turn into an ordinary choice of three cards.
- What would go wrong if the waves didn't wait during the duel.

## Step 53: balance and version 0.8.0 (2026-12-25)

### What was built

- **Hardly anything, on purpose.** The measurements showed that no number had to change. The cards of the polished shell and the whale lungs now each name their best partner.
- **Version 0.8.0**: in the project settings and the README.

### Measured

Bots with all upgrades, a crown and two crew members that hide, dive and dodge. Ten to twelve voyages per row. All of them also take a card after every wave.

| Aboard from the start | Sinks in wave | Ships sunk |
|---|---|---|
| Nothing: the normal game | 8.2 | 14.5 |
| Nothing, but always the strongest card instead of any | 8.4 | 17.3 |
| Three random finds | 10.0 | 31.4 |
| Big splash, ambush, whale lungs twice | 9.7 | 29.6 |
| Powder keg, fire shot, mirror shell | 9.9 | 31.6 |
| Powder keg, big splash, grapeshot | 10.5 | 37.0 |
| Four random finds | 9.9 | 30.0 |
| Mirror shell, ambush, polished shell twice | 10.1 | 33.3 |
| The same, hiding at every chance | 9.1 | 24.0 |

- **The combinations aren't too strong.** They only looked like it, because those ships started with three or four finds for free. Three random ones do about as well.
- **Every find alone** (six voyages each) reached between wave 8.2 and 10.0, except for the polished shell: 7.7, and 8.2 when measured again with twelve voyages.
- **A stronger polished shell** (3.5 instead of 2.5 seconds less rest) barely helped alone (8.4). It lifted the last combination from 10.1 to 10.9, higher than anything else. So the shell stays as it is: it
  is a find that needs partners.
- **Whale lungs** can't be judged this way. The bots always dive for the same short time and never run out of air.
- **Without upgrades**, bots now reach wave 4.7 (4.2 to 4.5 in earlier steps). The first waves stay as they were.

### Concepts

- **Compare with the right thing.** "Three finds reach wave 10" says nothing until you know what three *other* finds reach.
- **Balancing random things** means looking at the average and at the extremes: what does an ordinary voyage look like, and what does the luckiest one?
- **Look for the hole.** Whoever could hide all the time would make every other choice pointless. So a bot tried exactly that, and did worse.
- **Weak alone isn't the same as weak.** A find that only shines with others makes choosing interesting, as long as the player can see it. That is what the small print is for.
- **Not changing anything is a result, too.** Numbers that were measured and left alone are worth more than numbers changed on a feeling.
- **Know what a measurement can't tell.** Bots don't have fun. Whether a card is exciting is for people to say.

### Key files

- `data/finds/polished_shell.tres`, `data/finds/whale_lungs.tres`: `note`
- `project.godot`: `config/version`

### Before moving on, make sure you understand

- Why ships with three random finds had to be measured at all.
- Why making the weakest find stronger would have been the wrong answer.
- Which question about your own game you would let a bot answer, and which one never.

## Step 54: the whirlpool (2026-12-28)

The first step of v0.9, "The Kraken".

### What was built

- **A whirlpool on the map**, on every voyage of a captain with at least one crown. It lies 2400 to 3400 px from the start, has a mark on the
  minimap from the beginning, and all islands stay outside of its pull.
- **A current that catches ships.** It runs inward (up to 95 px/s) and around the middle (up to 120 px/s), and is at its worst 260 px from the middle.
  Without sails, the ship ends up in the eye. Crabs, frogs and rams are carried along just the same. Whoever dives passes below it.
- **A shader of its own**: rings of darker and darker water, with arms of foam winding into the middle.
- **Something in the deep.** Closer than 500 px, two eyes open and follow the ship, and the waves wait. Farther out than 600 px, they close, and the waves go on.
  Whoever brings a wave along has to finish it first.
- Two sounds: rushing water that gets louder as you come closer, and a growl.

### Concepts

- **Polar coordinates.** Usually a pixel has an x and a y. For everything round, another pair is handier: how *far* from the middle, and in which *direction* (`length()` and
  `atan()`). With the distance alone, you get rings; with the direction alone, spokes.
- **A spiral is a wheel with bent spokes.** The shader counts spokes around the circle and shifts the count the farther out a pixel is. That is one line of code. Taking away the time turns the
  wheel, and because the spokes are bent, the foam seems to run inward.
- **`fract()`** throws away everything before the decimal point. So a number that grows forever becomes one that runs from 0 to 1 again and again: a pattern that repeats.
- **`smoothstep(a, b, x)`** goes from 0 to 1 while x goes from a to b. With a and b close together, it draws an edge that is sharp but not jagged; far apart, a soft fade.
- **A field of forces.** `get_current(at)` answers for any spot in the world: which way does the water run here? The whirlpool doesn't know any ships, and no ship knows the whirlpool. They already
  asked the `SeaCurrent` every frame, so adding one more current there moved every ship in the game.
- **Two arrows, one current.** One points to the middle, the other a quarter turn beside it (`orthogonal()`). Added up, they make a path that winds inward.
- **Two limits instead of one** (hysteresis). The eyes open at 500 px but close only at 600. With a single line, a ship right on it would wake them and lull them many times a second. A thermostat works the same way.

### Measured

- The first numbers looked safe, because the *inward* pull was weaker than any ship. But both arrows together reached 178 px/s, more than a crab makes against a storm (136). A crab stood
  still in there for 90 seconds, sails up, with its nose toward its target. In a real wave, the next wave would have had to wait for it.
- Now the two together are at most 153 px/s, less than Old Barnacle makes against a storm without upgrades (157). In shifting wind, 20 fleets of five ships all got out: most in 3 to 10 seconds, the slowest in 27.
- Straight out against a storm with full sails takes 5 seconds without upgrades and 4 with all of them.
- On 120 maps, the nearest shore was 1034 px from the middle, and nobody important was left out. Sometimes there is one treasure island less than before.

### Key files

- `scenes/world/whirlpool.gdshader`: the drawing, in four numbered parts
- `scenes/world/whirlpool.gd`: `get_current()`, `is_in_den()`
- `scenes/world/whirlpool_visuals.gd`: the eyes
- `scenes/world/sea_current.gd`: adds up all currents
- `scenes/world/archipelago.gd`: keeps a spot free
- `scenes/world/main.gd`: `_open_whirlpool()`, `_watch_whirlpool()`

### Before moving on, make sure you understand

- What `far` and `angle` are in the shader, and which of them makes rings.
- Why no ship had to be changed to be pulled in (only diving is new).
- Why it matters that the eyes open and close at different distances.

## Step 55: the arms of the kraken (2026-12-29)

### What was built

- **Six arms** (`Tentacle`), each with its own health and some gold. They come out of the water close to the ship, at most three at a time.
- **Three attacks**: a slam onto a mark, a sweep over a red fan, and a grab that holds the ship and squeezes. Each has its answer, and a missed or blocked slam leaves the arm lying on the water.
- **One brain** (`Kraken`): it says which arm comes up where and whose turn it is. The fewer arms are left, the faster they strike. Nobody strikes while another arm holds the ship.
- **Movement from code** (`ArmChain`): no drawn animation at all. The tip goes somewhere, and the rest of the arm follows.
- Fleeing lets the kraken sleep, and its arms grow back. When all six are gone, it stays down for the rest of the voyage. Its head comes in step 56.

### Concepts

- **Inverse kinematics.** Usually you turn the shoulder, then the elbow, and see where the hand ends up. Here it is the other way round: you say where the hand should be, and the computer finds the elbow.
- **FABRIK**, a very simple way to do that. Put the tip on the goal and pull every link after it. Now the base is in the wrong place, so put it back and pull all links after *it*. After a few rounds both ends fit. There
  isn't a single angle in it.
- **`Line2D`**: a ribbon through a row of points. Its **Width Curve** makes it thick at the start and thin at the end.
- **The `draw` signal.** A node draws itself first and its children on top. The suckers have to be on top of the ribbons, so the last child, an empty node, says when it is its turn, and the script draws on it.
- **Brain and body.** An arm knows *how* to slam, the kraken knows *when*. Six arms that each decided for themselves would sometimes all strike at once.
- **Logic and picture have to agree.** The hit of a sweep is measured along a straight line. While the picture showed a bow, the ship was hit by an arm that didn't touch it. So a sweeping arm stretches out.
- **Two ways to be slowed down.** Chains set `hold` on the ship's motor, and an arm sets `grip`. With one variable for both, chains falling off would have freed the ship from the arm.

### Measured

- **The den was too small.** At first, the ship had to stay within 600 px. A fast ship slipped out by accident twelve times in two minutes, and every time all arms healed. Now the kraken wakes at 500 px and lets go only at 900.
- **Drawing.** The first arms were made of hundreds of circles, and four of them took 10 ms per frame. At 60 frames per second there are only 16.7 ms for everything. As ribbons, they take 1 ms.
- **Bots with all upgrades and no finds** (six fights each): a careless one loses 71 to 163 of its 200 health and needs 39 to 72 seconds. One that dodges everything it can loses 15 to 58, and needs longer.
- Sailing straight out took 4 to 10 seconds without any upgrades, and cost at most 43 health.

### Key files

- `scripts/arm_chain.gd`: `reach_for()`, ten lines that move the whole arm
- `scenes/kraken/tentacle.gd`: the phases, `_strike()`, `_land()`, `_grab()`
- `scenes/kraken/tentacle_visuals.gd`: from the chain to the ribbons
- `scenes/kraken/kraken.gd`: `_send_up_arm()`, `_send_attack()`
- `scripts/components/ship_motor.gd`: `grip`

### Before moving on, make sure you understand

- Why the chain is pulled twice, once from each end.
- What the kraken decides, and what an arm decides.
- Why it is a problem when a picture and a hitbox disagree, even if both look fine alone.

## Step 56: the head of the kraken (2026-12-29)

### What was built

- **The head** (`KrakenHead`) comes up in the eye of the whirlpool when the arms have lost half of their health. All arms pull back for a moment to make room.
- **Two health bars, one after the other.** The first is for all arms together, with a notch at half. Then the bar fills up again for the head. Six dots below it show the arms that are left.
- **Ink** (`InkCloud`): three blobs burst around the ship and hide the marks of the arms. They hurt nobody, and the current carries them along.
- **A wave** (`KrakenWave`): first a deep breath and a red circle that shows how far it gets, then a wall of water. It throws cannonballs back and shoves the ship. A dive or the shell is the answer.
- **Fury** below 40% of its health: a red face, faster attacks, three arms at once again, and two lost arms grow back.
- When the head has had enough, everything sinks and stays down for the rest of the voyage. The proper ending comes in step 57. There is an empty hollow on its forehead: something is missing there.

### Concepts

- **A fight in parts.** `_is_head_out` says which part it is. `get_health()` and `get_turning_points()` answer for the part that counts, so the main scene and the bar don't need to know that there are two.
- **Working out the state instead of remembering it.** When the ship comes back, `_is_head_due()` looks at the health of arms and head and knows where the fight has to go on. No extra variable has to be reset after fleeing, so none can be forgotten.
- **One director, two kinds of actors.** The brain has one clock for the arms and one for the head. They are connected in two places: no wave while an arm is busy, and no arm strikes for 2.4 seconds after a deep breath.
- **Reusing a part for something else.** The head has a `CannonBattery` that never fires. It only says what a cannonball is like that has been thrown back. The mirror shell already needed the same: `Cannonball.throw_back()` is now public and serves both.
- **Handing over a function.** Ink drifts with the current, but the kraken doesn't know the whirlpool. It gets a **`Callable`**, a variable that holds a function, and simply calls it.
- **Drawing order as a rule of the game.** Ink only hides a mark because it is drawn later. Same `z_index`, further down in the tree. So the node for the ink is moved behind the arms with `move_child(_ink, -1)`.
- **A ring that can't be missed.** A wave moves 7 px per frame and a cannonball 8 px toward it. If the wave only checked a thin line, balls could jump over it. So its wall is 44 px thick.

### Measured

- With 600 health for the head, a careless ship with all upgrades and four finds won in 34 to 52 seconds: short for the biggest boss of the game. With 900 it takes 31 to 70 seconds and wins 6 of 8 fights, three of them with less than a fifth of its health.
- A bot that dodges very well is still hardly hurt, and a ship without any upgrades has no chance. Both are for step 58.
- Whoever keeps firing into waves notices it: one careless bot was hit by 15 of its own cannonballs.
- Head, three arms, ink and a wave together cost about 1 ms per frame.

### Key files

- `scenes/kraken/kraken.gd`: `_is_head_due()`, `_send_up_head()`, `_send_head_move()`
- `scenes/kraken/kraken_head.gd`: the phases of the head, `_throw_ink()`
- `scenes/kraken/kraken_wave.gd`: `_throw_back_balls()`, `_wash_over_prey()`
- `scenes/kraken/ink_cloud.gd`, `scenes/kraken/kraken_head_visuals.gd`
- `scenes/ui/boss_bar.gd`: the dots

### Before moving on, make sure you understand

- Why the main scene doesn't need to know which part of the fight it is to fill the bar.
- What would go wrong if the ink came before the arms in the scene tree.
- Why it is better to look at the health than to remember "the head was out" when the ship comes back.

## Step 57: the pearl (2026-12-29)

### What was built

- **The end of the story**, told at sea in ten short steps (`KrakenFinale`). The kraken isn't wicked: the crabs stole its pearl and put it into the Admiral's crown. That is why the whirlpool only opens to somebody who has won that crown.
- **The kraken is calmed, not killed.** The head stays up, looks sad, gets its pearl and smiles. The whirlpool closes, and the crab navy gives up for the rest of the voyage.
- **Inky**, a baby kraken, joins the crew. Its **big hug** holds up to three ships nearby for five seconds. Until then, its card in the cove only shows a dark shape and "???".
- **Credits** (`Credits`) after the first time, on the way home. Later there is a button for them in the cove.
- **Rematches**: 15% more health and 7% faster moves each time, up to the third. The story is shorter then, and instead of a new friend there is extra gold.

### Concepts

- **A cutscene is a list.** `play()` reads like a script for a play: every line with `await` waits until that part is over. As a state machine, it would need a phase, a timer and a `match` branch for every line.
- **Cutting.** While the screen is dark, the ship is put in its place and the camera jumps. Nobody sees it. Films do the same.
- **Set up and pay off.** An empty hollow on the forehead (step 56), a pearl on the crown: things the player has seen long before they mean something. That is how a story gets by with 40 words.
- **Save first, then celebrate.** Everything is saved before the story begins. Whoever closes the game in the middle loses nothing.
- **`Engine.time_scale`** makes the whole game run faster. Holding a key hurries the story, without a second way through it for those who skip. It belongs to the engine and not to the scene, so `_exit_tree()` has to put it back.
- **`process_mode`** can freeze a part of the game. The coins on the water have only so long to live. In the first version, they faded away during the story, and nobody could collect them.
- **One effect, two causes.** The big hug is a `Shot`, like chain shot, only that nobody fires it. The ships needed no new code. Even the flagship shrugs off half of it, as it does with chains.
- **Licenses.** Godot is free, but its license text has to come with every game. `Engine.get_license_text()` returns it, and it is at the end of the credits.

### Measured

- The story takes 31 seconds the first time, and 3 when hurried on a rematch.
- How strong Inky and the rematches are is not measured yet. That is step 58.

### Key files

- `scenes/kraken/kraken_finale.gd`: `play()`, the whole story on one page
- `scenes/world/main.gd`: `_on_kraken_beaten()`
- `scenes/crew/big_hug.gd`, `data/shots/hug.tres`, `data/crew/inky.tres`
- `scenes/ui/credits.gd`: the texts are in the Inspector, in `lines`
- `scripts/pearl_art.gd`: the pearl on the crown, in the air and on the forehead

### Before moving on, make sure you understand

- What `await` does, and what the rest of the game does in the meantime.
- Why the game saves before the story and not after it.
- Why `Engine.time_scale` has to be put back, and why `_exit_tree()` is a good place for that.

## Step 58: balance and version 0.9.0 (2026-12-29)

### What was built

- **The kraken's strength follows the ship's upgrades**, like the flagship's. Its health and damage start at 0.8 of the numbers in the Inspector, and every upgrade level adds 0.04. For a ship with everything, that makes 1.6.
- **Softer rematches**: 8% more health and 4% faster moves each time, instead of 15% and 7%.
- **Inky** holds ships for 6 seconds instead of 5, and is ready again after 25 seconds instead of 30.
- **Version 0.9.0**: in the project settings and the README.

### Measured

The goal: all upgrades and four or five finds should win about half of the time. A new bot reacts like a person. It is half a second late and misses a third of the attacks. Every fight starts with full health.

Before, this bot won 11 of 12 fights with all upgrades and four finds, but only 4 of 12 with every upgrade at level 3 and three finds. So one number for everybody couldn't work.

| Ship | Player | Wins |
|---|---|---|
| All upgrades, no finds | like a person | 0 of 12 |
| All upgrades, 3 finds | like a person | 11 of 24 |
| **All upgrades, 4 finds** | like a person | **26 of 48** |
| All upgrades, 5 finds | like a person | 19 of 24 |
| All upgrades, 4 finds | never dodges | 1 of 12 |
| All upgrades, 4 finds | dodges very well | 10 of 12 |
| First rematch, 4 finds | like a person | 6 of 12 |
| Third rematch, 4 finds | like a person | 5 of 12 |

Do upgrades help at all if they make the kraken stronger, too? With three finds, at different starting points:

| Upgrades | 0.5 + 0.055 per level | 0.6 + 0.05 per level | **0.8 + 0.04 per level** |
|---|---|---|---|
| None | 7 of 12 | 10 of 24 | **3 of 24** |
| All at level 2 | 7 of 12 | 13 of 24 | **4 of 24** |
| All at level 3 | 6 of 12 | 13 of 24 | **8 of 24** |
| All at level 5 | | 11 of 24 | **11 of 24** (same strength, measured once) |

- **Whole voyages** with Patch and a second crew member, ten each: Gale reaches wave 8.1, Inky 8.4, Boomer 8.6, Misty 8.7. Before the change, Inky was at 8.2. All of these are too close together to call anybody the best.

### Concepts

- **Scaling and its trap.** When opponents grow with the player, upgrades can become worthless without anybody noticing. The cure: opponents may grow, but more slowly than the player. The last table is the test for that.
- **A bot for every kind of player.** One that never dodges and one that always does only show the two ends. Most people are in between, so that is what the game is tuned for.
- **Check the measuring tool.** At first, the bots drifted out of the whirlpool while dodging. The kraken healed, and fights ended in a draw after four minutes. It looked like a problem of the game, but it was one of the bots.
- **Chance is bigger than it looks.** The same ship won 12 of 12 fights in one round and 20 of 24 in the next. Differences of two or three wins mean nothing with so few fights.

### Key files

- `scenes/world/main.gd`: `kraken_at_first`, `kraken_added_per_level` (group Fame)
- `scenes/kraken/kraken.gd`: `toughness`, `health_per_rematch`, `haste_per_rematch`
- `scenes/crew/big_hug.tscn`, `data/shots/hug.tres`

### Before moving on, make sure you understand

- Why the kraken may grow with the upgrades, but not as fast as they help.
- Why one table says more than one playtest, and what a playtest tells you that no table can.

## Step 59: music (2026-12-29)

### What was built

- **Five pieces, one tune** (`tools/make_music.gd`): a music box in the cove, a concertina at sea, horns in minor for the bosses, everybody together for the credits. The fifth is only the drums for the sea.
- **`Music`**, the second autoload: it plays one piece at a time and fades to the next. It is quieter while the game is paused, and silent when a voyage ends, because the end has a tune of its own.
- **The drums at sea** come in when a fight begins and go again slowly afterwards. The tune never breaks off. Ashore they play at half strength.
- **`main.gd`** chooses the piece (`_choose_music()`): the boss piece whenever a boss has a bar on the screen, the cove's piece while the kraken's story is told, and the sea for everything else.
- A `Music` bus with a little reverb.

### Concepts

- **When an autoload is right.** Until now `GameState` was the only one. Music is the second good reason: a scene change throws away the whole old scene, and the music has to survive that.
- **Crossfading** takes two players. While one gets quieter, the other gets louder.
- **Adaptive music.** `AudioStreamSynchronized` plays several tracks exactly in step. The game only changes how loud each of them is.
- **Decibels.** Ears don't hear in steps of equal size, so loudspeakers count differently: 6 less is half as much. `linear_to_db()` translates.
- **A tune is text.** `"D5:2 E5:1"` is a D for two eighths and an E for one. A chord is three notes that sound good together, and the tune mostly uses notes of the chord below it.
- **A motif.** The same tune in different dress ties the game together. In minor, three changed notes are enough to make it sound like trouble.
- **Keys must match.** The jingles were in C and the new music in D, so "wave cleared" would have sounded wrong. Now all of it is in C, except for the boss piece, which matches the boss horn in D.
- **A string from noise** (Karplus-Strong): a bit of noise runs in a circle and gets smoother every round. That sounds like a plucked string, and the length of the circle is the pitch.
- **Loops without a seam.** What still rings when the piece ends is added to its beginning.
- **OGG or WAV.** A WAV file stores every number, an OGG only what ears notice. These pieces take 0.5 MB each instead of about 6.

### A mistake worth remembering

Whoever left in the middle of a fight heard drums at the beginning of the next voyage. The music outlives the scene, and so did the tension. Everything in an autoload has to be reset by hand, because nobody throws it away.

### Measured, not heard

Every instrument is in tune, all bars are complete, all pieces are about equally loud, and a recording of the bus shows no gap, neither at the changes nor where a piece starts again. Whether it is *nice* is for people to say.

### Key files

- `tools/make_music.gd`: the notes at the top, one function per piece
- `scenes/music/music.gd`: `play()`, `tension`
- `scenes/world/main.gd`: `_choose_music()`

### Before moving on, make sure you understand

- Why music can't belong to the scene of the sea.
- Why the tune doesn't break off when a wave comes.
- What can go wrong with a value that outlives its scene.

## Step 60: settings (2026-12-29)

### What was built

- **A settings screen**, reached from the cove and from the pause screen: volume of the music, volume of the sounds, everything on or off, how much the screen shakes, and full screen. It works with mouse, keyboard and gamepad.
- **`Settings`**, the third autoload, with a file of its own. The sound switch moved there from the saved game.
- **Start from the beginning** (only in the cove), with a question first. The old game isn't deleted: it is set aside, and a button switches back to it.
- **A bug from a real playtest**: a frog whose last coin was worth more than the room left in its purse asked for a tenth coin out of nine while drawing. Nobody saw it, but the log was full of errors.

### Concepts

- **Settings aren't progress.** They describe the player and not the game, so they have a file of their own. Starting over doesn't touch them.
- **A slider and ears.** At half the strength, a sound is still far more than half as loud for us. So the slider's value is squared before `linear_to_db()` turns it into decibels, and the middle sounds like the middle.
- **A setter** (`var x: set(value):`) is code that runs whenever a value is changed. Here it applies the change, tells everybody and saves, so nobody can forget one of them.
- **Wait before writing.** Dragging a slider changes the value many times a second. The file is written once it has been quiet for 0.4 seconds.
- **Showing isn't changing.** `set_value_no_signal()` moves a slider without reporting it. Otherwise showing the settings would change them.
- **Protecting players from mistakes**: ask first, choose the harmless answer beforehand, say what happens, and best of all make it possible to take it back. The question alone isn't enough: people click it away.
- **Focus**: the button that hears Enter and the space bar. A hidden button would keep on listening, so a screen gives the focus back when it closes.
- **Less shaking** is there for people who get sick from it. Such a setting costs little and lets more people play.

### A mistake worth remembering

A drawing trusted that a share is never more than 1. The place that works it out has to make sure of that (`get_load()`). Logs of real playtests find what tests don't look for.

### Key files

- `scripts/settings.gd`: the settings and what they do
- `scripts/game_state.gd`: `start_over()`, `switch_game()`, `_take_from()`
- `scenes/ui/settings_screen.gd`: the screen

### Before moving on, make sure you understand

- Why the settings don't belong in the saved game.
- What happens between moving a slider and the change being on the disk.
- Why "No, go back" is already chosen when the question appears.
