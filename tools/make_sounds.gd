extends SceneTree
## Makes the game's placeholder sounds, the way the placeholder art is drawn with code. Run from
## the project folder:
##
##   godot --headless --path . --script res://tools/make_sounds.gd
##
## It writes assets/audio/*.wav. To use a recording instead, replace the file and keep its name.
##
## A sound is a long list of numbers: where the loudspeaker is, 44100 times a second, from -1 to
## 1. A smooth wave gives a tone, random numbers give noise, and both fading out quickly is
## already half a cannon.

const RATE: int = 44100
const FOLDER: String = "res://assets/audio/"
## These play in a loop, so they must not fade out at the end.
const LOOPS: Array[String] = ["sea", "whirlpool"]

var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	_random.seed = 1  # the same sounds every time
	_save("cannon", _make_cannon(), 0.9)
	_save("hit", _make_hit(), 0.85)
	_save("splash", _make_splash(), 0.7)
	_save("coin", _make_coin(), 0.6)
	_save("buy", _make_buy(), 0.7)
	_save("treasure", _make_treasure(), 0.7)
	_save("repair", _make_repair(), 0.7)
	_save("sail", _make_sail(), 0.6)
	_save("tick", _make_tick(), 0.4)
	_save("wave_started", _make_wave_started(), 0.55)
	_save("wave_cleared", _make_wave_cleared(), 0.7)
	_save("came_home", _make_came_home(), 0.7)
	_save("shipwrecked", _make_shipwrecked(), 0.5)
	_save("victory", _make_victory(), 0.75)
	_save("sea", _make_sea(), 0.6)
	_save("load", _make_load(), 0.8)
	_save("gust", _make_gust(), 0.7)
	_save("puff", _make_puff(), 0.7)
	_save("aboard", _make_aboard(), 0.6)
	_save("tuck", _make_tuck(), 0.7)
	_save("bounce", _make_bounce(), 0.8)
	_save("dive", _make_dive(), 0.7)
	_save("gull_cry", _make_gull_cry(), 0.6)
	_save("swoop", _make_swoop(), 0.6)
	_save("dizzy", _make_dizzy(), 0.5)
	_save("step", _make_step(), 0.4)
	_save("swing", _make_swing(), 0.5)
	_save("knock", _make_knock(), 0.6)
	_save("smash", _make_smash(), 0.75)
	_save("ouch", _make_ouch(), 0.65)
	_save("clack", _make_clack(), 0.7)
	_save("alert", _make_alert(), 0.5)
	_save("coconut", _make_coconut(), 0.7)
	_save("unlock", _make_unlock(), 0.7)
	_save("boss_horn", _make_boss_horn(), 0.65)
	_save("whistle", _make_whistle(), 0.5)
	_save("ignite", _make_ignite(), 0.6)
	_save("chain", _make_chain(), 0.6)
	_save("croak", _make_croak(), 0.6)
	_save("whirlpool", _make_whirlpool(), 0.6)
	_save("growl", _make_growl(), 0.8)
	_save("squelch", _make_squelch(), 0.7)
	quit()


# Something catches fire: a deep whoosh, and then it crackles.
func _make_ignite() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.9)
	_mix(sound, _swell(_noise(0.45, 300.0, 1400.0, 4.0), 0.1), 0.0, 1.0)
	for i: int in 14:
		_mix(sound, _noise(0.03, 5000.0, 2500.0, 90.0), 0.2 + _random.randf() * 0.6, _random.randf_range(0.2, 0.6))
	return sound


# A chain wraps around something: small links, closer and closer together.
func _make_chain() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.6)
	var at: float = 0.0
	for i: int in 9:
		_mix(sound, _bell(_random.randf_range(1500.0, 2600.0), 0.12, 38.0), at, _random.randf_range(0.5, 1.0))
		_mix(sound, _noise(0.02, 6000.0, 3000.0, 120.0), at, 0.4)
		at += lerpf(0.075, 0.03, i / 8.0)
	return sound


# "Ribbit": two rattling notes, the second one higher.
func _make_croak() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.45)
	for i: int in 9:
		_mix(sound, _tone(330.0, 240.0, 0.03, 50.0), i * 0.016, 0.4 + 0.07 * i)
	for i: int in 11:
		_mix(sound, _tone(480.0 + 14.0 * i, 380.0, 0.03, 50.0), 0.2 + i * 0.014, 1.0 - 0.05 * i)
	return sound


# Eight seconds of rushing water that goes around twice. A loop, made like the sea: a bit more is made than needed
# and faded over the beginning.
func _make_whirlpool() -> PackedFloat32Array:
	const SECONDS: int = 8
	var deep: PackedFloat32Array = _noise(SECONDS + 1.0, 170.0, 170.0, 0.0)
	var rush: PackedFloat32Array = _noise(SECONDS + 1.0, 900.0, 900.0, 0.0)
	var sound: PackedFloat32Array = _silence(SECONDS)
	for i: int in sound.size():
		var deep_now: float = deep[i]
		var rush_now: float = rush[i]
		if i < RATE:
			var share: float = float(i) / RATE
			deep_now = deep_now * sqrt(share) + deep[i + sound.size()] * sqrt(1.0 - share)
			rush_now = rush_now * sqrt(share) + rush[i + sound.size()] * sqrt(1.0 - share)
		var turn: float = 0.5 + 0.5 * sin(TAU * i / RATE / 4.0)  # once around every 4 seconds
		sound[i] = deep_now * 1.7 + rush_now * (0.25 + 0.5 * turn)
	return sound


# Something very big, very far down: a low, rough note that sinks, with bubbles after it.
func _make_growl() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(2.8)
	_mix(sound, _swell(_tone(74.0, 41.0, 2.4, 0.8), 0.35), 0.0, 1.0)
	_mix(sound, _swell(_tone(112.0, 60.0, 2.4, 1.0), 0.35), 0.0, 0.6)
	_mix(sound, _swell(_noise(2.4, 260.0, 120.0, 0.9), 0.4), 0.0, 1.1)
	for i: int in sound.size():
		sound[i] *= 0.7 + 0.3 * sin(TAU * 17.0 * i / RATE)  # the rattle in its throat
	for i: int in 12:
		var pitch: float = _random.randf_range(160.0, 420.0)
		_mix(sound, _tone(pitch, pitch * 1.9, 0.08, 22.0), 1.3 + 0.11 * i + _random.randf() * 0.06, 0.25)
	return _overdrive(sound, 1.6)


# Something wet and slippery with suckers on it: a slurp upward, then three pops.
func _make_squelch() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.8)
	_mix(sound, _swell(_noise(0.4, 250.0, 1100.0, 3.0), 0.12), 0.0, 1.0)
	_mix(sound, _swell(_tone(95.0, 230.0, 0.35, 4.0), 0.08), 0.0, 0.7)
	for i: int in 3:
		_mix(sound, _tone(240.0 + 70.0 * i, 620.0 + 90.0 * i, 0.06, 30.0), 0.36 + 0.1 * i, 0.8)
	return sound


# Something heavy falling from the sky.
func _make_whistle() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(2.4)
	_mix(sound, _swell(_tone(1750.0, 480.0, 2.35, 0.4), 0.9), 0.0, 1.0)
	_mix(sound, _swell(_noise(2.35, 2600.0, 900.0, 0.4), 1.3), 0.0, 0.35)
	return sound


# A huge ship's horn: two deep notes, the second one lower and longer.
func _make_boss_horn() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(2.6)
	_mix(sound, _horn(98.0, 0.7), 0.0, 1.0)
	_mix(sound, _horn(147.0, 0.7), 0.0, 0.5)
	_mix(sound, _horn(73.4, 1.7), 0.75, 1.0)
	_mix(sound, _horn(110.0, 1.7), 0.75, 0.5)
	return sound


# A small foot in dry sand.
func _make_step() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.14)
	_mix(sound, _swell(_noise(0.12, 3200.0, 1100.0, 32.0), 0.012), 0.0, 1.0)
	_mix(sound, _tone(150.0, 90.0, 0.08, 45.0), 0.0, 0.5)
	return sound


# A blade through the air.
func _make_swing() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.24)
	_mix(sound, _swell(_noise(0.2, 1500.0, 5200.0, 12.0), 0.07), 0.0, 1.0)
	return sound


# A blade against a barrel that holds.
func _make_knock() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.22)
	_mix(sound, _tone(310.0, 240.0, 0.18, 28.0), 0.0, 1.0)
	_mix(sound, _tone(690.0, 610.0, 0.1, 50.0), 0.0, 0.4)
	_mix(sound, _noise(0.04, 5000.0, 2000.0, 90.0), 0.0, 0.6)
	return sound


# Wood breaking: one big crack, then smaller ones as the pieces come down.
func _make_smash() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.55)
	_mix(sound, _noise(0.2, 5500.0, 900.0, 20.0), 0.0, 1.0)
	_mix(sound, _tone(210.0, 90.0, 0.2, 20.0), 0.0, 0.8)
	for i: int in 5:
		var at: float = 0.09 + 0.07 * i + _random.randf_range(0.0, 0.03)
		_mix(sound, _tone(_random.randf_range(380.0, 720.0), 300.0, 0.07, 60.0), at, 0.4 - 0.06 * i)
		_mix(sound, _noise(0.04, 4000.0, 1500.0, 90.0), at, 0.35 - 0.05 * i)
	return sound


# A small turtle says ow.
func _make_ouch() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.3)
	_mix(sound, _tone(760.0, 330.0, 0.26, 11.0), 0.0, 1.0)
	_mix(sound, _tone(1520.0, 660.0, 0.2, 18.0), 0.0, 0.3)
	_mix(sound, _noise(0.06, 2500.0, 800.0, 60.0), 0.0, 0.7)
	return sound


# A blade on a crab's hard back.
func _make_clack() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.2)
	_mix(sound, _tone(880.0, 700.0, 0.12, 40.0), 0.0, 1.0)
	_mix(sound, _tone(1900.0, 1650.0, 0.08, 60.0), 0.0, 0.5)
	_mix(sound, _noise(0.05, 7000.0, 2500.0, 80.0), 0.0, 0.8)
	return sound


# A padlock clicks open, and chains rattle to the ground.
func _make_unlock() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.75)
	_mix(sound, _tone(1900.0, 1700.0, 0.06, 60.0), 0.0, 0.8)
	_mix(sound, _tone(900.0, 820.0, 0.12, 30.0), 0.07, 1.0)
	for i: int in 7:
		_mix(sound, _tone(1500.0 + 260.0 * (i % 3), 1400.0, 0.07, 45.0), 0.2 + 0.055 * i, 0.5 - 0.05 * i)
	return sound


# A coconut cracks open: hollow, with two halves falling apart.
func _make_coconut() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.32)
	_mix(sound, _tone(520.0, 400.0, 0.16, 26.0), 0.0, 1.0)
	_mix(sound, _noise(0.06, 5000.0, 1800.0, 60.0), 0.0, 0.8)
	_mix(sound, _tone(640.0, 560.0, 0.1, 40.0), 0.09, 0.45)
	_mix(sound, _tone(590.0, 520.0, 0.1, 40.0), 0.16, 0.3)
	return sound


# Huh? Two quick notes, the second one higher.
func _make_alert() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.3)
	_mix(sound, _tone(420.0, 440.0, 0.1, 22.0), 0.0, 0.8)
	_mix(sound, _tone(680.0, 760.0, 0.18, 16.0), 0.09, 1.0)
	return sound


# Everything goes in with a soft, hollow thump.
func _make_tuck() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.3)
	_mix(sound, _swell(_noise(0.16, 700.0, 1800.0, 10.0), 0.05), 0.0, 0.7)
	_mix(sound, _tone(230.0, 95.0, 0.22, 16.0), 0.07, 1.0)
	return sound


# Bonk: an empty shell rings like a big coconut.
func _make_bounce() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.45)
	_mix(sound, _tone(430.0, 330.0, 0.4, 13.0), 0.0, 1.0)
	_mix(sound, _tone(1010.0, 900.0, 0.25, 26.0), 0.0, 0.45)
	_mix(sound, _tone(1720.0, 1650.0, 0.12, 45.0), 0.0, 0.25)
	_mix(sound, _noise(0.05, 7000.0, 3000.0, 80.0), 0.0, 0.6)
	return sound


# Going under: a gulp, and bubbles that come up slower and slower.
func _make_dive() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(1.3)
	_mix(sound, _tone(300.0, 90.0, 0.3, 9.0), 0.0, 1.0)
	_mix(sound, _swell(_noise(0.9, 900.0, 200.0, 4.0), 0.06), 0.0, 0.7)
	var at: float = 0.12
	for i: int in 9:
		var pitch: float = _random.randf_range(240.0, 520.0)
		_mix(sound, _tone(pitch, pitch * 2.1, 0.08, 26.0), at, 0.45 * (1.0 - at * 0.6))
		at += 0.06 + 0.014 * i
	return sound


# "Kyow! Kyow!" Each cry jumps up and slides down, and overtones make it shrill.
func _make_gull_cry() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.85)
	for at: float in [0.0, 0.34]:
		for overtone: int in range(1, 5):
			var volume: float = 1.0 / overtone
			_mix(sound, _swell(_tone(850.0 * overtone, 1450.0 * overtone, 0.08, 1.0), 0.02), at, volume)
			_mix(sound, _tone(1450.0 * overtone, 780.0 * overtone, 0.3, 7.0), at + 0.08, volume)
	return _overdrive(sound, 1.3)


# Air rushing past, louder and higher the closer it gets.
func _make_swoop() -> PackedFloat32Array:
	return _swell(_noise(0.6, 500.0, 4200.0, 1.0), 0.45)


# Little birds going round a sore head: chirps that get lower and slower.
func _make_dizzy() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(1.2)
	var at: float = 0.0
	for i: int in 5:
		var pitch: float = 2100.0 - 190.0 * i
		_mix(sound, _swell(_tone(pitch, pitch * 1.35, 0.07, 6.0), 0.015), at, 0.8)
		_mix(sound, _tone(pitch * 1.35, pitch * 0.9, 0.12, 14.0), at + 0.07, 0.8)
		at += 0.17 + 0.02 * i
	return sound


# A deep thump that drops in pitch, a blast of noise that gets duller, and a rumble after it.
func _make_cannon() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(1.1)
	_mix(sound, _tone(135.0, 36.0, 0.6, 7.0), 0.0, 1.0)
	_mix(sound, _noise(0.7, 5000.0, 260.0, 8.0), 0.0, 1.3)
	_mix(sound, _noise(1.1, 320.0, 110.0, 3.5), 0.02, 1.4)
	return _overdrive(sound, 2.2)


# A knock on wood, a crack, and splinters rattling down.
func _make_hit() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.5)
	_mix(sound, _tone(240.0, 85.0, 0.25, 18.0), 0.0, 1.0)
	_mix(sound, _noise(0.2, 6000.0, 1500.0, 28.0), 0.0, 1.0)
	for i: int in 7:
		var at: float = _random.randf_range(0.04, 0.3)
		_mix(sound, _tone(_random.randf_range(500.0, 1100.0), 380.0, 0.05, 70.0), at, 0.45 * (1.0 - at))
		_mix(sound, _noise(0.04, 7000.0, 3000.0, 90.0), at, 0.5 * (1.0 - at))
	return _overdrive(sound, 1.5)


# Water is noise that swells and fades, with bubbles: short tones that slide up.
func _make_splash() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.8)
	_mix(sound, _swell(_noise(0.7, 2600.0, 700.0, 5.0), 0.03), 0.0, 1.2)
	_mix(sound, _swell(_noise(0.5, 7000.0, 3500.0, 8.0), 0.05), 0.03, 0.35)
	for i: int in 9:
		var pitch: float = _random.randf_range(320.0, 850.0)
		_mix(sound, _tone(pitch, pitch * 1.9, 0.06, 35.0), _random.randf_range(0.08, 0.6), 0.22)
	return sound


func _make_coin() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.45)
	_mix(sound, _bell(1318.5, 0.2, 16.0), 0.0, 0.7)
	_mix(sound, _bell(1760.0, 0.4, 10.0), 0.055, 1.0)
	return sound


# A purse of coins put down on the counter.
func _make_buy() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.8)
	_mix(sound, _tone(210.0, 110.0, 0.12, 30.0), 0.0, 0.9)
	var pitches: Array[float] = [1568.0, 2093.0, 1760.0, 2349.0, 2637.0]
	for i: int in pitches.size():
		_mix(sound, _bell(pitches[i], 0.45, 11.0), 0.05 * i, 0.6)
	return sound


func _make_treasure() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(1.3)
	_mix(sound, _tone(170.0, 95.0, 0.15, 24.0), 0.0, 0.8)  # the lid
	var pitches: Array[float] = [784.0, 880.0, 1046.5, 1174.7, 1318.5, 1568.0, 2093.0]
	for i: int in pitches.size():
		_mix(sound, _bell(pitches[i], 0.6, 6.0), 0.12 + 0.065 * i, 0.6)
	return sound


# Three strokes of a hammer.
func _make_repair() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.85)
	for i: int in 3:
		var at: float = 0.24 * i
		_mix(sound, _tone(640.0 + 60.0 * i, 420.0, 0.1, 38.0), at, 1.0)
		_mix(sound, _tone(180.0, 120.0, 0.1, 40.0), at, 0.7)
		_mix(sound, _noise(0.03, 7000.0, 3000.0, 120.0), at, 0.7)
	return sound


# Cloth catching the wind: soft noise that flutters.
func _make_sail() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _swell(_noise(0.5, 900.0, 2600.0, 5.0), 0.12)
	for i: int in sound.size():
		sound[i] *= 0.65 + 0.35 * sin(TAU * 19.0 * i / RATE)
	return sound


func _make_tick() -> PackedFloat32Array:
	return _tone(760.0, 520.0, 0.07, 60.0)


# A big seashell blown twice, low and then higher: the crab navy is coming.
func _make_wave_started() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(1.6)
	_mix(sound, _horn(174.6, 0.38), 0.0, 0.85)
	_mix(sound, _horn(261.6, 0.95), 0.4, 1.0)
	return sound


func _make_wave_cleared() -> PackedFloat32Array:
	return _melody([523.3, 659.3, 784.0, 1046.5], [0.0, 0.11, 0.22, 0.36], 4.5)


func _make_came_home() -> PackedFloat32Array:
	return _melody([392.0, 523.3, 659.3, 587.3, 784.0, 523.3, 1046.5], [0.0, 0.2, 0.4, 0.62, 0.84, 1.15, 1.15], 3.0)


# A fanfare: three short calls, then a chord of three horns, with bells on top.
func _make_victory() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(3.4)
	for i: int in 3:
		_mix(sound, _horn(392.0, 0.12), 0.17 * i, 0.8)
	_mix(sound, _horn(523.3, 0.38), 0.55, 0.9)
	_mix(sound, _horn(466.2, 0.22), 1.0, 0.8)
	for pitch: float in [523.3, 659.3, 784.0]:
		_mix(sound, _horn(pitch, 1.5), 1.3, 0.6)
	_mix(sound, _melody([1046.5, 1318.5, 1568.0, 2093.0], [0.0, 0.12, 0.24, 0.36], 3.0), 1.3, 0.5)
	return sound


# Four notes trudging down, the last one the longest.
func _make_shipwrecked() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(2.5)
	var pitches: Array[float] = [293.7, 277.2, 261.6, 246.9]
	for i: int in pitches.size():
		_mix(sound, _horn(pitches[i], 1.1 if i == 3 else 0.34), 0.42 * i, 0.9)
	return sound


# Twelve seconds of waves rolling in twice. It plays in a loop, so the end has to run into the
# beginning: one more second is made and faded over the first one.
func _make_sea() -> PackedFloat32Array:
	const SECONDS: int = 12
	var deep: PackedFloat32Array = _noise(SECONDS + 1.0, 420.0, 420.0, 0.0)
	var foam: PackedFloat32Array = _noise(SECONDS + 1.0, 2400.0, 2400.0, 0.0)
	var sound: PackedFloat32Array = _silence(SECONDS)
	for i: int in SECONDS * RATE:
		var fade_in: float = minf(float(i) / RATE, 1.0)
		var roll: float = 0.5 + 0.5 * sin(TAU * i / RATE / 6.0)  # one wave every 6 seconds
		var hiss: float = 0.5 + 0.5 * sin(TAU * i / RATE / 6.0 - 0.9)  # the foam comes a bit later
		var deep_now: float = deep[i]
		var foam_now: float = foam[i]
		if fade_in < 1.0:
			# Two different noises: square roots keep the loudness even during the change.
			deep_now = deep_now * sqrt(fade_in) + deep[i + SECONDS * RATE] * sqrt(1.0 - fade_in)
			foam_now = foam_now * sqrt(fade_in) + foam[i + SECONDS * RATE] * sqrt(1.0 - fade_in)
		sound[i] = deep_now * (0.45 + 0.55 * roll) * 1.6 + foam_now * (0.08 + 0.5 * hiss * hiss) * 0.45
	return sound


# Cannonballs rolling in and two heavy iron clunks.
func _make_load() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.6)
	for i: int in 5:
		_mix(sound, _tone(150.0 + 25.0 * i, 110.0, 0.05, 45.0), 0.035 * i, 0.5)
	for at: float in [0.2, 0.32]:
		_mix(sound, _tone(230.0, 90.0, 0.2, 20.0), at, 1.0)
		_mix(sound, _bell(610.0, 0.2, 26.0), at, 0.5)
		_mix(sound, _noise(0.05, 5000.0, 1500.0, 70.0), at, 0.8)
	return _overdrive(sound, 1.4)


# Wind: noise that swells up and dies down, with a whistle in it.
func _make_gust() -> PackedFloat32Array:
	const SECONDS: float = 1.8
	var sound: PackedFloat32Array = _swell(_noise(SECONDS, 600.0, 1500.0, 1.8), 0.4)
	_mix(sound, _swell(_tone(420.0, 760.0, SECONDS, 3.0), 0.5), 0.0, 0.22)
	for i: int in sound.size():
		sound[i] *= 0.8 + 0.2 * sin(TAU * 5.0 * i / RATE)
	return sound


# A soft thump and a long hiss.
func _make_puff() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(1.3)
	_mix(sound, _tone(150.0, 50.0, 0.3, 14.0), 0.0, 1.0)
	_mix(sound, _swell(_noise(1.3, 2600.0, 500.0, 3.5), 0.03), 0.0, 1.0)
	return sound


# Two steps on the gangplank.
func _make_aboard() -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(0.4)
	for i: int in 2:
		_mix(sound, _tone(250.0 + 70.0 * i, 130.0, 0.14, 30.0), 0.13 * i, 1.0)
		_mix(sound, _noise(0.03, 3000.0, 1200.0, 110.0), 0.13 * i, 0.4)
	return sound


func _silence(seconds: float) -> PackedFloat32Array:
	var sound: PackedFloat32Array = PackedFloat32Array()
	sound.resize(roundi(seconds * RATE))
	return sound


## Adds a sound into another one, starting `at` seconds. What doesn't fit is cut off.
func _mix(into: PackedFloat32Array, sound: PackedFloat32Array, at: float, volume: float) -> void:
	var start: int = roundi(at * RATE)
	for i: int in mini(sound.size(), into.size() - start):
		into[start + i] += sound[i] * volume


## A tone sliding from one pitch to another. `fade` is how quickly it dies away.
func _tone(from_pitch: float, to_pitch: float, seconds: float, fade: float) -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(seconds)
	var phase: float = 0.0
	for i: int in sound.size():
		var t: float = float(i) / RATE
		phase += TAU * from_pitch * pow(to_pitch / from_pitch, t / seconds) / RATE
		sound[i] = sin(phase) * exp(-t * fade)
	return sound


## Noise with everything above a certain pitch softened, like hearing it through a wall. That
## limit slides from `from_pitch` to `to_pitch`.
func _noise(seconds: float, from_pitch: float, to_pitch: float, fade: float) -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(seconds)
	var once: float = 0.0
	var twice: float = 0.0
	for i: int in sound.size():
		var t: float = float(i) / RATE
		var limit: float = from_pitch * pow(to_pitch / from_pitch, t / seconds)
		# Each step only goes part of the way to the next random value, so quick jumps get lost.
		var step: float = 1.0 - exp(-TAU * limit / RATE)
		once += (_random.randf_range(-1.0, 1.0) - once) * step
		twice += (once - twice) * step
		# The lower the limit, the quieter the result; this makes up for it.
		sound[i] = twice * exp(-t * fade) / sqrt(step)
	return sound


## Makes a sound start softly instead of at once.
func _swell(sound: PackedFloat32Array, seconds: float) -> PackedFloat32Array:
	for i: int in mini(roundi(seconds * RATE), sound.size()):
		sound[i] *= float(i) / (seconds * RATE)
	return sound


## A struck piece of metal: a tone with higher, slightly "wrong" tones on top that die sooner.
func _bell(pitch: float, seconds: float, fade: float) -> PackedFloat32Array:
	var sound: PackedFloat32Array = _tone(pitch, pitch, seconds, fade)
	_mix(sound, _tone(pitch * 2.76, pitch * 2.76, seconds, fade * 2.0), 0.0, 0.3)
	_mix(sound, _tone(pitch * 5.4, pitch * 5.4, seconds, fade * 4.0), 0.0, 0.12)
	return sound


## A blown note: a tone and its overtones, with a slight wobble.
func _horn(pitch: float, seconds: float) -> PackedFloat32Array:
	const ATTACK: float = 0.06
	const RELEASE: float = 0.12
	var sound: PackedFloat32Array = _silence(seconds + RELEASE)
	var phase: float = 0.0
	for i: int in sound.size():
		var t: float = float(i) / RATE
		var wobble: float = 1.0 + 0.008 * sin(TAU * 5.5 * t) * minf(t * 3.0, 1.0)
		var slide: float = 1.0 - 0.06 * exp(-t * 25.0)  # it takes a moment to hit the note
		phase += TAU * pitch * wobble * slide / RATE
		var value: float = 0.0
		for overtone: int in range(1, 7):
			value += sin(phase * overtone) / pow(overtone, 1.4)
		value *= 0.55 + 0.45 * exp(-t * 4.0)  # strongest at the start, then the breath runs out
		sound[i] = value * minf(t / ATTACK, 1.0) * clampf((seconds + RELEASE - t) / RELEASE, 0.0, 1.0)
	return sound


## Plucked notes, like a steel drum: `pitches[i]` starts at `times[i]` seconds.
func _melody(pitches: Array[float], times: Array[float], fade: float) -> PackedFloat32Array:
	var sound: PackedFloat32Array = _silence(times[-1] + 1.2)
	for i: int in pitches.size():
		_mix(sound, _tone(pitches[i], pitches[i], 1.2, fade), times[i], 0.6)
		_mix(sound, _tone(pitches[i] * 2.0, pitches[i] * 2.0, 1.0, fade * 1.8), times[i], 0.25)
		_mix(sound, _tone(pitches[i] * 3.01, pitches[i] * 3.01, 0.6, fade * 3.0), times[i], 0.12)
	return sound


## Squashes the loudest parts, which makes a sound fuller and rougher.
func _overdrive(sound: PackedFloat32Array, strength: float) -> PackedFloat32Array:
	for i: int in sound.size():
		sound[i] = tanh(sound[i] * strength)
	return sound


## Makes the loudest moment `peak` loud and writes the file.
func _save(title: String, sound: PackedFloat32Array, peak: float) -> void:
	const FADE_OUT: int = 400  # samples; a sound that stops dead would click
	var loudest: float = 0.0
	for value: float in sound:
		loudest = maxf(loudest, absf(value))
	var data: PackedByteArray = PackedByteArray()
	data.resize(sound.size() * 2)
	for i: int in sound.size():
		var ending: float = minf((sound.size() - i) / float(FADE_OUT), 1.0) if not title in LOOPS else 1.0
		data.encode_s16(i * 2, roundi(sound[i] / loudest * peak * ending * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	var error: Error = wav.save_to_wav(FOLDER + title + ".wav")
	print("make_sounds: %s.wav, %.2f s, %s" % [title, float(sound.size()) / RATE, error_string(error)])
