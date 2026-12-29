extends SceneTree
## Écrit la musique de nuit, game/music/night/*.wav : godot --headless --path game -s "$PWD/tools/night_music.gd"
##
## Le thème du jour, note pour note, même tempo et même longueur : sound.gd joue les deux ensemble et passe de l'un à l'autre.
## La nuit : mélodie une octave plus bas, à la flûte ; arpège rare, en clochettes ; nappe et basse longue ; presque pas de
## percussions ; beaucoup d'écho. Tout s'écrit en boucle : ce qui dépasse la fin revient au début.

const RATE := Synth.RATE
const N := 1764000                       # 40 secondes : 256 doubles croches à 96 à la noire
const STEP := N / 256.0
const STEMS := ["bass", "arp", "lead", "hat"]
const LEVEL := [.088, .021, .046, .0050]                          # niveau moyen de chaque piste, proche de celui du jour
const BASS := ["A", "A", "F", "F", "D", "D", "E", "E", "A", "A", "C", "G", "F", "D", "E", "E"]
const ROOT := {A = 45, F = 41, D = 38, E = 40, C = 48, G = 43}                      # notes MIDI ; 45 : la à 110 Hz
const CHORD := {A = [57, 60, 64, 71], F = [57, 60, 65, 69], D = [57, 62, 65, 69], E = [56, 59, 64, 68], C = [55, 60, 64, 67], G = [55, 59, 62, 67]}
const LEAD := [[0, 76, 6], [8, 74, 2], [10, 72, 4], [16, 71, 10], [32, 72, 6], [40, 69, 6], [48, 65, 4], [52, 67, 4], [56, 69, 8],
	[64, 77, 6], [72, 76, 2], [74, 74, 6], [80, 69, 10], [96, 71, 6], [104, 76, 4], [108, 74, 4], [112, 68, 12],
	[128, 81, 4], [132, 79, 2], [134, 76, 8], [144, 76, 2], [146, 74, 2], [148, 72, 10], [160, 79, 6], [168, 76, 6],
	[176, 74, 4], [180, 71, 4], [184, 67, 6], [192, 69, 4], [196, 72, 4], [200, 77, 8], [208, 76, 4], [212, 74, 8],
	[224, 71, 6], [232, 68, 4], [236, 71, 4], [240, 69, 12]]

var out: Array[PackedFloat32Array] = []

func _initialize() -> void:
	seed(1997)
	for i in 4: out.append(PackedFloat32Array())
	var group := WorkerThreadPool.add_group_task(_render, 4)
	WorkerThreadPool.wait_for_group_task_completion(group)
	DirAccess.make_dir_recursive_absolute("res://music/night")
	for i in 4:
		var power := 0.0; var peak := 0.0
		for v in out[i]: power += v * v
		var k: float = LEVEL[i] / sqrt(power / N)
		for j in N: out[i][j] *= k; peak = maxf(peak, absf(out[i][j]))
		print("%-6s crete %.3f" % [STEMS[i], peak])
		Synth.to_stream(out[i]).save_to_wav("res://music/night/%s.wav" % STEMS[i])
	quit()

func _render(i: int) -> void:
	var b := PackedFloat32Array(); b.resize(N)
	match i:
		0: b = _bass(b)
		1: b = _echo(_bells(b), .55)
		2: b = _echo(_lead(b), .42)
		3: b = _brush(b)
	out[i] = b

static func hz(midi: float) -> float: return 440 * pow(2, (midi - 69) / 12)

## Voix ronde : un sinus et ses harmoniques parts, qui enfle puis s'éteint. Durées en doubles croches.
static func voice(b: PackedFloat32Array, at: float, f: float, d: float, g: float, attack: float, release: float, parts: Array, vibrato := 0.0) -> PackedFloat32Array:
	var n := int((d + release) * STEP); var o := int(at * STEP); var p := randf()
	for i in n:
		var t := i / STEP
		var a := smoothstep(0, attack, t) * (1 - smoothstep(d, d + release, t))
		var x := 0.0
		for h in parts.size(): x += sin(p * TAU * (h + 1)) * parts[h]
		b[(o + i) % N] += x * g * a
		p += f * (1 + vibrato * sin(TAU * 4.6 * i / RATE) * smoothstep(1.5, 5, t)) / RATE
		if p >= 1: p -= 1
	return b

## Clochette : elle sonne et s'éteint ; son éclat aigu disparaît le premier.
static func bell(b: PackedFloat32Array, at: float, f: float, g: float) -> PackedFloat32Array:
	var o := int(at * STEP); var n := int(RATE * 1.6)
	for i in n:
		var t := float(i) / RATE
		var a := minf(1, t / .004) * (1 - t / 1.6)
		b[(o + i) % N] += g * a * (sin(TAU * f * t) * exp(-3.2 * t) + .32 * sin(TAU * f * 4.0 * t) * exp(-14.0 * t) + .12 * sin(TAU * f * 6.7 * t) * exp(-26.0 * t))
	return b

static func _echo(b: PackedFloat32Array, wet: float) -> PackedFloat32Array:
	var dry := b.duplicate()
	for k in 6:
		var shift := int(3 * STEP * (k + 1)); var g := wet * pow(.62, k)
		for i in N: b[i] += dry[posmod(i - shift, N)] * g
	return b

static func _bass(b: PackedFloat32Array) -> PackedFloat32Array:
	for bar in 16:
		var r: int = ROOT[BASS[bar]]
		b = voice(b, bar * 16, hz(r), 13, .50, .5, 4, [1.0, .22, .06])
		b = voice(b, bar * 16 + 10, hz(r + 7), 4, .16, .6, 3, [1.0, .15])
		for m: int in CHORD[BASS[bar]]:                           # nappe : chaque accord déborde sur le suivant
			b = voice(b, bar * 16, hz(m), 14, .046, 5, 6, [1.0, .30, .16, .05])
			b = voice(b, bar * 16, hz(m) * 1.004, 14, .038, 6, 6, [1.0, .24, .10])
	return b

static func _bells(b: PackedFloat32Array) -> PackedFloat32Array:
	for bar in 16:
		var c: Array = CHORD[BASS[bar]]
		var play := [[0, 2], [6, 3], [10, 1]] if bar % 2 == 0 else [[2, 1], [8, 2], [11, 3], [14, 0]]
		for k: Array in play: b = bell(b, bar * 16 + k[0], hz(c[k[1]] + 12), 1.0 if k[0] % 8 == 0 else .7)
	return b

static func _lead(b: PackedFloat32Array) -> PackedFloat32Array:
	for n: Array in LEAD:
		b = voice(b, n[0], hz(n[1] - 12), n[2] * .92, 1.0, .45, 1.4, [1.0, .20, .12, .03], .006)
		b = voice(b, n[0], hz(n[1]), n[2] * .7, .07, .8, 1.5, [1.0], .006)
	return b

static func _brush(b: PackedFloat32Array) -> PackedFloat32Array:
	for s in 256:
		var g := 1.0 if s % 16 == 4 or s % 16 == 12 else .30 if s % 4 == 2 else 0.0
		if g == 0: continue
		var o := int(s * STEP); var n := int(RATE * (.22 if g == 1 else .06)); var y := 0.0; var z := 0.0
		for i in n:
			var t := float(i) / n
			var x := randf() * 2 - 1
			y += .42 * (x - y); z += .10 * (y - z)                # souffle doux, sans grave ni sifflement
			b[(o + i) % N] += (y - z) * g * smoothstep(0, .18, t) * pow(1 - t, 2)
	return b
