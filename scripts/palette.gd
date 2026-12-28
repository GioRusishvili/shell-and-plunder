@tool
class_name Palette
extends RefCounted
## The game's shared color palette for placeholder art: bright, tropical, friendly.
## Use these constants instead of typing colors by hand, so everything matches.
## (@tool lets editor-side drawing scripts read these colors too.)

# Sea (keep in step with the defaults in scenes/world/ocean.gdshader)
const OCEAN := Color("34b4de")
const OCEAN_DEEP := Color("2392c8")
const FOAM := Color("c4f1ff")
const SHADOW := Color(0.04, 0.2, 0.35, 0.22)

# Turtles
const TURTLE_SKIN := Color("8fdc6a")
const SHELL := Color("3d9a45")
const SHELL_LIGHT := Color("5cbf55")
const TURTLE_OUTLINE := Color("2f6b2a")

# Crab navy
const CRAB := Color("ff7a4d")
const CRAB_LIGHT := Color("ffb08a")
const CRAB_DARK := Color("b8422a")
const NAVY := Color("3d5fc4")
const NAVY_DARK := Color("27397a")

# The frog pirates
const FROG := Color("a06be0")
const FROG_LIGHT := Color("d9b8ff")
const FROG_DARK := Color("5b3696")
const FROG_CAPTAIN := Color("f5b93a")
const FROG_CAPTAIN_SPOT := Color("3b56b5")
const FROG_CAPTAIN_DARK := Color("7c4a14")

# The whirlpool, and who lives in it
const WHIRLPOOL := Color("1c74b0")
const WHIRLPOOL_DEEP := Color("081e42")
const KRAKEN := Color("d9508c")
const KRAKEN_LIGHT := Color("ffb3d1")
const KRAKEN_OUTLINE := Color("7a1f52")
const KRAKEN_DARK := Color("2b1140")
const PEARL := Color("fff4f8")
const PEARL_SHADE := Color("e3c4dc")
const KRAKEN_INK := Color("170b26")
const KRAKEN_EYE := Color("ffd84a")

# The seagull air force
const GULL := Color("f7fafc")
const GULL_WING := Color("b9c9d8")
const GULL_DARK := Color("5a6c7e")

# Island
const SAND := Color("f9e2a6")
const SAND_WET := Color("e6c486")
const LEAF := Color("63c25c")
const GRASS := Color("b5dc7a")

# Ship parts
const WOOD := Color("c98b4f")
const WOOD_DARK := Color("8f5a2e")
const SAIL := Color("fff4d6")
const SAIL_SHADE := Color("e8d6ab")
const IRON := Color("3b4552")
const IRON_LIGHT := Color("6b7b8c")

# Accents
const PIRATE_RED := Color("e8483f")
const PIRATE_RED_DARK := Color("8a2420")
const GOLD := Color("ffc93c")
const GOLD_DARK := Color("b9771a")
const INK := Color("1d2b36")
const WHITE := Color("ffffff")
const BLUSH := Color("ff9fb0")
