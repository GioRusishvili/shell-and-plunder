extends SceneTree
## Makes the game's music, the way make_sounds.gd makes its sounds. Run from the project folder:
##
##   godot --headless --path . --script res://tools/make_music.gd           # everything
##   godot --headless --path . --script res://tools/make_music.gd -- boss   # only one piece
##
## It writes assets/music/*.ogg, and needs the program ffmpeg for that. To use a recording instead, replace the file and
## keep its name.
##
## All pieces are the same tune in different dress. The notes are written down below as text: "D5:2" is the note D in
## the fifth octave, two eighths long, and "-:3" is a rest. A bar has six eighths, like a sea shanty.

const RATE: int = 32000
const FOLDER: String = "res://assets/music/"
const EIGHTHS_IN_BAR: int = 6
const PIECES: Array[String] = ["cove", "sea", "sea_drums", "boss", "credits"]

# The tune has two halves of eight bars each, and so have its chords. "G/A" are two chords in one bar.
const TUNE_A: String = "D5:2 E5:1 F#5:2 A5:1 | F#5:2 E5:1 D5:3 | G5:2 F#5:1 G5:2 B5:1 | A5:3 E5:3 | F#5:2 G5:1 A5:2 F#5:1 | D5:2 E5:1 F#5:3 | G5:1 F#5:1 E5:1 E5:2 C#5:1 | D5:6"
const CHORDS_A: String = "D D G A D Bm G/A D"
const TUNE_B: String = "B5:3 A5:2 F#5:1 | A5:3 F#5:3 | G5:2 A5:1 B5:2 G5:1 | A5:6 | G5:2 F#5:1 E5:2 G5:1 | F#5:2 E5:1 D5:3 | B4:2 D5:1 E5:2 C#5:1 | D5:6"
const CHORDS_B: String = "Bm F#m G D Em D G/A D"
# In minor, the same tune sounds like trouble.
const DARK_TUNE_A: String = "D5:2 E5:1 F5:2 A5:1 | F5:2 E5:1 D5:3 | G5:2 F5:1 G5:2 A#5:1 | A5:3 E5:3 | F5:2 G5:1 A5:2 F5:1 | D5:2 F5:1 A#5:3 | G5:1 F5:1 D5:1 E5:2 C#5:1 | D5:6"
const DARK_CHORDS_A: String = "Dm Dm Gm A Dm A# Gm/A Dm"
const DARK_TUNE_B: String = "A#5:3 A5:2 F5:1 | A5:3 F5:3 | G5:2 A5:1 A#5:2 G5:1 | A5:6 | G5:2 F5:1 D5:2 G5:1 | F5:2 E5:1 D5:3 | E5:2 D5:1 E5:2 C#5:1 | D5:6"
const DARK_CHORDS_B: String = "A# F Gm Dm Gm Dm A Dm"

# The notes are written in D, but the jingles in make_sounds.gd are in C. Two keys lower, both fit together. The horn that
# announces a boss is in D, so that piece stays where it is.
const LIKE_THE_JINGLES: int = -2

const NOTE_NAMES: Array[String] = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

var _random: RandomNumberGenerator = RandomNumberGenerator.new()
# The piece that is being made: both loudspeakers, and how long an eighth is.
var _left: PackedFloat32Array
var _right: PackedFloat32Array
var _eighth: float = 0.25
var _transposed: int = 0
# The same note comes again and again, so each is only made once.
var _notes_made: Dictionary[String, PackedFloat32Array] = {}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	for piece: String in PIECES:
		if wanted.is_empty() or piece in wanted:
			_random.seed = 1  # the same music every time
			_notes_made.clear()
			call("_make_" + piece)
	quit()


# At home: a music box and a harp, slow and sleepy.
func _make_cove() -> void:
	_begin(24, 0.36)
	_tune(_music_box, TUNE_A, 0, 0, 0.5, 0.15)
	_tune(_music_box, TUNE_B, 8, 0, 0.5, 0.15)
	for part: Array in [[CHORDS_A, 0], [CHORDS_B, 8], [CHORDS_A, 16]]:
		_harp(part[0], part[1], 0.34)
		_pad(part[0], part[1], 0.10)
	_tune(_music_box, "-:6 | -:3 A5:1 F#5:1 D5:1 | -:6 | -:3 E5:1 A5:1 C#6:1 | -:6 | -:3 D5:1 F#5:1 B5:1 | -:6 | D6:6", 16, 0, 0.3, -0.3)
	_save("cove", 0.5)


# At sea: a concertina and a plucked bass. Sometimes the tune rests, or it would get on everybody's nerves.
func _make_sea() -> void:
	_begin(32, 0.238)
	_tune(_concertina, TUNE_A, 0, 0, 0.26, -0.15)
	_tune(_concertina, TUNE_B, 8, 0, 0.26, -0.15)
	for part: Array in [[CHORDS_A, 0], [CHORDS_B, 8], [CHORDS_A, 16], [CHORDS_B, 24]]:
		_um_pa_pa(part[0], part[1], 0.55, 0.26)
	_harp(CHORDS_A, 16, 0.36)
	_pad(CHORDS_A, 16, 0.13)
	_tune(_music_box, TUNE_B, 24, 0, 0.32, 0.25)
	_save("sea", 0.5)


# The same length and the same chords as the piece above, so that both can play at once.
func _make_sea_drums() -> void:
	_begin(32, 0.238)
	for bar: int in 32:
		_drum_bar(bar, 0.75, bar % 8 == 7)
	for part: Array in [[CHORDS_A, 0], [CHORDS_B, 8], [CHORDS_A, 16], [CHORDS_B, 24]]:
		_gallop(part[0], part[1], 0.4)
	_low_horns(CHORDS_A, 16, 0.2)
	_low_horns(CHORDS_B, 24, 0.2)
	_save("sea_drums", 0.6)


# Faster, louder, in minor.
func _make_boss() -> void:
	_begin(32, 0.185, 0)
	for bar: int in 32:
		_drum_bar(bar, 0.9, bar % 4 == 3)
	for part: Array in [[DARK_CHORDS_A, 0], [DARK_CHORDS_B, 8], [DARK_CHORDS_A, 16], [DARK_CHORDS_B, 24]]:
		_gallop(part[0], part[1], 0.42)
		_low_horns(part[0], part[1], 0.13)
	_tune(_horn, DARK_TUNE_A, 0, -1, 0.55, -0.1)
	_tune(_horn, DARK_TUNE_B, 8, -1, 0.55, -0.1)
	_tune(_concertina, DARK_TUNE_A, 16, 0, 0.24, 0.25)
	_tune(_horn, DARK_TUNE_A, 16, -1, 0.4, -0.2)
	_pad(DARK_CHORDS_B, 24, 0.12)
	_tune(_concertina, DARK_TUNE_B, 24, 0, 0.3, 0.1)
	_save("boss", 0.6)


# Everybody plays, one after the other.
func _make_credits() -> void:
	_begin(32, 0.27)
	_tune(_music_box, TUNE_A, 0, 0, 0.45, 0.2)
	_harp(CHORDS_A, 0, 0.32)
	_tune(_concertina, TUNE_A, 8, 0, 0.26, -0.15)
	_um_pa_pa(CHORDS_A, 8, 0.5, 0.26)
	_tune(_concertina, TUNE_B, 16, 0, 0.26, -0.15)
	_um_pa_pa(CHORDS_B, 16, 0.5, 0.26)
	_pad(CHORDS_B, 16, 0.12)
	_tune(_concertina, TUNE_A, 24, 0, 0.24, -0.15)
	_tune(_music_box, TUNE_A, 24, 1, 0.2, 0.3)
	_um_pa_pa(CHORDS_A, 24, 0.5, 0.26)
	_low_horns(CHORDS_A, 24, 0.14)
	_pad(CHORDS_A, 24, 0.12)
	for bar: int in range(16, 32):
		_drum_bar(bar, 0.35, bar % 8 == 7)
	_save("credits", 0.55)


# --- Parts of an arrangement ---

# One instrument plays a line of notes. `octaves` moves it up or down, `side` is -1 for left and 1 for right.
func _tune(instrument: Callable, notes: String, first_bar: int, octaves: int, volume: float, side: float) -> void:
	var at: float = first_bar * EIGHTHS_IN_BAR
	for word: String in notes.split(" ", false):
		if word == "|":
			continue
		var length: float = word.get_slice(":", 1).to_float()
		if not word.begins_with("-"):
			_play(instrument, _to_pitch(word.get_slice(":", 0)) + octaves * 12, at, length, volume, side)
		at += length


# Broken chords, up and down again.
func _harp(chords: String, first_bar: int, volume: float) -> void:
	for half: Array in _read_chords(chords, first_bar):
		var chord: Array[int] = half[1]
		var steps: Array[int] = [chord[0], chord[2], chord[0] + 12]
		if int(half[0]) % EIGHTHS_IN_BAR != 0:
			steps = [chord[1] + 12, chord[0] + 12, chord[2]]
		for i: int in 3:
			_play(_pluck, steps[i], half[0] + i, 4.0, volume * (1.0 if i == 0 else 0.75), -0.35 + 0.25 * i)


# Bass, chord, bass, chord: what makes a shanty rock like a ship.
func _um_pa_pa(chords: String, first_bar: int, bass: float, strum: float) -> void:
	for half: Array in _read_chords(chords, first_bar):
		var chord: Array[int] = half[1]
		var is_second: bool = int(half[0]) % EIGHTHS_IN_BAR != 0
		_play(_pluck, (chord[2] - 12 if is_second else chord[0]) - 12, half[0], 3.0, bass, 0.0)
		for i: int in 3:
			_play(_pluck, chord[i] + 12, half[0] + 2.0 + i * 0.06, 1.5, strum, 0.3)


# Long, soft chords in the background.
func _pad(chords: String, first_bar: int, volume: float) -> void:
	for half: Array in _read_chords(chords, first_bar):
		for i: int in 3:
			_play(_strings, half[1][i] + 12, half[0], 3.4, volume, -0.5 + 0.5 * i)


# A bass that is in a hurry.
func _gallop(chords: String, first_bar: int, volume: float) -> void:
	for half: Array in _read_chords(chords, first_bar):
		for step: Array in [[0.0, 1.0], [1.0, 0.55], [2.0, 0.75]]:
			_play(_pluck, half[1][0] - 12, half[0] + step[0], 1.2, volume * step[1], 0.0)


# The lowest and the highest note of each chord, held for as long as it lasts.
func _low_horns(chords: String, first_bar: int, volume: float) -> void:
	for half: Array in _read_chords(chords, first_bar):
		_play(_horn, half[1][0], half[0], 2.8, volume, -0.25)
		_play(_horn, half[1][2], half[0], 2.8, volume * 0.8, 0.25)


func _drum_bar(bar: int, volume: float, has_fill: bool) -> void:
	var at: float = bar * EIGHTHS_IN_BAR
	_play(_big_drum, 38, at, 2.0, volume, 0.0)
	_play(_big_drum, 43, at + 3.0, 2.0, volume * 0.6, -0.15)
	_play(_brush, 60, at + 3.0, 1.0, volume * 0.35, 0.15)
	for i: int in EIGHTHS_IN_BAR:
		_play(_shaker, 60, at + i, 0.5, volume * (0.16 if i % 3 == 0 else 0.09), 0.4)
	if has_fill:
		for i: int in 3:
			_play(_big_drum, 50 - i * 3, at + 3.0 + i, 1.5, volume * 0.55, -0.4 + 0.4 * i)


# --- Reading notes ---

# "F#5" -> 78. The number says how many keys of a piano it is from the lowest C.
func _to_pitch(title: String) -> int:
	return NOTE_NAMES.find(title.left(-1)) + 12 * (title.right(1).to_int() + 1)


# For every half bar: when it begins, in eighths, and the three notes of its chord.
func _read_chords(chords: String, first_bar: int) -> Array[Array]:
	var halves: Array[Array] = []
	var bar: int = first_bar
	for word: String in chords.split(" ", false):
		for half: int in 2:
			var title: String = word.get_slice("/", half) if "/" in word else word
			var root: int = _to_pitch(title.trim_suffix("m") + "3")
			if root > _to_pitch("G3"):
				root -= 12  # keeps all chords close to each other
			var notes: Array[int] = [root, root + (3 if title.ends_with("m") else 4), root + 7]
			halves.append([bar * EIGHTHS_IN_BAR + half * 3, notes])
		bar += 1
	return halves


# --- Instruments: each returns one note ---

func _music_box(hertz: float, seconds: float) -> PackedFloat32Array:
	var note: PackedFloat32Array = _silence(maxf(seconds, 0.6) + 1.4)
	for i: int in note.size():
		var t: float = float(i) / RATE
		note[i] = (sin(TAU * hertz * t) * exp(-2.6 * t) + 0.35 * sin(TAU * hertz * 2.0 * t) * exp(-5.0 * t) + 0.12 * sin(TAU * hertz * 5.4 * t) * exp(-16.0 * t)) * minf(t * 400.0, 1.0)
	return note


# A string: a bit of noise runs in a circle and gets smoother with every round. The length of the circle is the pitch.
func _pluck(hertz: float, seconds: float) -> PackedFloat32Array:
	var note: PackedFloat32Array = _silence(seconds + 0.5)
	var period: float = RATE / hertz - 0.5
	var whole: int = floori(period)
	var part: float = period - whole
	var string: PackedFloat32Array = _silence(float(whole + 2) / RATE)
	string.resize(whole + 1)
	var soft: float = 0.0
	for i: int in string.size():
		soft = lerpf(soft, _random.randf_range(-1.0, 1.0), 0.45)
		string[i] = soft
	var keep: float = pow(0.001, 1.0 / (hertz * (1.1 + 160.0 / hertz)))
	var at: int = 0
	var before: float = 0.0
	for i: int in note.size():
		var next: int = (at + 1) % string.size()
		var value: float = lerpf(string[next], string[at], part)
		note[i] = value * minf(float(note.size() - i) / 3000.0, 1.0)
		string[at] = (value + before) * 0.5 * keep
		before = value
		at = next
	return note


# Two reeds that are not quite in tune with each other.
func _concertina(hertz: float, seconds: float) -> PackedFloat32Array:
	return _pipe(hertz, seconds, [1.0, 0.55, 0.4, 0.22, 0.14, 0.08], [0.9975, 1.0025], 0.05, 0.1, 0.0)


func _strings(hertz: float, seconds: float) -> PackedFloat32Array:
	return _pipe(hertz, seconds, [1.0, 0.45, 0.22, 0.1], [0.996, 1.0, 1.004], 0.35, 0.5, 0.0)


func _horn(hertz: float, seconds: float) -> PackedFloat32Array:
	return _pipe(hertz, seconds, [1.0, 0.8, 0.6, 0.38, 0.22, 0.12, 0.07], [0.9985, 1.0015], 0.06, 0.12, 5.0)


# Whatever can hold a note: some overtones, played by several voices. With a `swell` above 0 the high ones come later.
func _pipe(hertz: float, seconds: float, overtones: Array, voices: Array, attack: float, release: float, swell: float) -> PackedFloat32Array:
	var note: PackedFloat32Array = _silence(seconds + release)
	for voice: float in voices:
		var start: float = _random.randf() * TAU
		for n: int in overtones.size():
			var step: float = TAU * hertz * voice * (n + 1) / RATE
			if step > PI * 0.8:
				continue  # too high for this many numbers a second
			var strength: float = overtones[n] / voices.size()
			for i: int in note.size():
				var t: float = float(i) / RATE
				var loud: float = strength if swell <= 0.0 or n < 2 else strength * (1.0 - exp(-swell * t))
				note[i] += sin(start * (n + 1) + step * i) * loud
	for i: int in note.size():
		var t: float = float(i) / RATE
		note[i] *= smoothstep(0.0, attack, t) * (1.0 - smoothstep(seconds, seconds + release, t))
	return note


func _big_drum(hertz: float, _seconds: float) -> PackedFloat32Array:
	var note: PackedFloat32Array = _silence(0.6)
	var turn: float = 0.0
	for i: int in note.size():
		var t: float = float(i) / RATE
		turn += TAU * hertz * (1.0 + 1.2 * exp(-28.0 * t)) / RATE
		note[i] = sin(turn) * exp(-8.0 * t) + _random.randf_range(-1.0, 1.0) * 0.15 * exp(-90.0 * t)
	return note


func _brush(_hertz: float, _seconds: float) -> PackedFloat32Array:
	return _hiss(0.22, 0.35, 20.0)


func _shaker(_hertz: float, _seconds: float) -> PackedFloat32Array:
	return _hiss(0.09, 0.9, 45.0)


# Noise that fades. `thin` takes away the low part.
func _hiss(seconds: float, thin: float, fade: float) -> PackedFloat32Array:
	var note: PackedFloat32Array = _silence(seconds)
	var low: float = 0.0
	for i: int in note.size():
		var t: float = float(i) / RATE
		var value: float = _random.randf_range(-1.0, 1.0)
		low = lerpf(low, value, 0.3)
		note[i] = (value - low * thin) * exp(-fade * t) * minf(t * 300.0, 1.0)
	return note


# --- Putting it together ---

func _silence(seconds: float) -> PackedFloat32Array:
	var sound: PackedFloat32Array = PackedFloat32Array()
	sound.resize(roundi(seconds * RATE))
	return sound


func _begin(bars: int, eighth: float, transposed: int = LIKE_THE_JINGLES) -> void:
	_eighth = eighth
	_transposed = transposed
	_left = _silence(bars * EIGHTHS_IN_BAR * eighth)
	_right = _silence(bars * EIGHTHS_IN_BAR * eighth)


# Adds one note. `at` and `length` are in eighths. What rings on after the end is added to the beginning, so nobody hears
# where the loop starts again. Nobody plays like a clock, so every note is a bit early or late, louder or softer.
func _play(instrument: Callable, pitch: int, at: float, length: float, volume: float, side: float) -> void:
	pitch += _transposed
	var key: String = "%s %d %.2f" % [instrument.get_method(), pitch, length]
	if not _notes_made.has(key):
		_notes_made[key] = instrument.call(440.0 * pow(2.0, (pitch - 69) / 12.0), length * _eighth)
	var note: PackedFloat32Array = _notes_made[key]
	var first: int = roundi((at * _eighth + _random.randf_range(-0.006, 0.006)) * RATE)
	var loud: float = volume * _random.randf_range(0.88, 1.0)
	var loud_left: float = loud * sqrt(0.5 - side * 0.5) * sqrt(2.0)
	var loud_right: float = loud * sqrt(0.5 + side * 0.5) * sqrt(2.0)
	for i: int in note.size():
		var spot: int = posmod(first + i, _left.size())
		_left[spot] += note[i] * loud_left
		_right[spot] += note[i] * loud_right


# As a WAV file first, which Godot can write, and then ffmpeg makes it ten times smaller.
func _save(title: String, peak: float) -> void:
	var loudest: float = 0.0
	for i: int in _left.size():
		loudest = maxf(loudest, maxf(absf(_left[i]), absf(_right[i])))
	var data: PackedByteArray = PackedByteArray()
	data.resize(_left.size() * 4)
	for i: int in _left.size():
		data.encode_s16(i * 4, roundi(_left[i] / loudest * peak * 32767.0))
		data.encode_s16(i * 4 + 2, roundi(_right[i] / loudest * peak * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = RATE
	wav.data = data
	var raw: String = OS.get_user_data_dir().path_join("%s.wav" % title)
	var finished: String = ProjectSettings.globalize_path(FOLDER + title + ".ogg")
	wav.save_to_wav(raw)
	var answer: Array = []
	var code: int = OS.execute("ffmpeg", ["-y", "-loglevel", "error", "-i", raw, "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", finished], answer, true)
	DirAccess.remove_absolute(raw)
	print("make_music: %s.ogg, %.2f s, %s" % [title, float(_left.size()) / RATE, "OK" if code == 0 else "ffmpeg failed: %s" % [answer]])
