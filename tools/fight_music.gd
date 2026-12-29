extends SceneTree
## Écrit la musique de combat, game/music/fight/*.wav : godot --headless --path game -s "$PWD/tools/fight_music.gd"
##
## C'est le thème des puzzles, note pour note, rendu inquiétant par quatre moyens :
## - chaque si devient un si bémol (mode phrygien) : seconde mineure sur la, triton sur mi ;
## - mélodie une octave plus bas, hachée, désaccordée, qui s'affaisse à la fin des notes longues ;
## - basse serrée qui bute sur le demi-ton au-dessus ;
## - une cinquième piste, « dread » : bourdon qui bat, sirène, cloche fêlée.
## Tout s'écrit en boucle : ce qui dépasse la fin revient au début, sans couture.

const RATE := Synth.RATE
const STEP := 5906                       # une double croche à 112 à la noire
const N := 256 * STEP
const STEMS := ["bass", "arp", "lead", "hat", "dread"]
const BASS := ["A", "A", "F", "F", "D", "D", "E", "E", "A", "A", "C", "G", "F", "D", "E", "E"]
const ROOT := {A = 45, F = 41, D = 38, E = 40, C = 48, G = 43}                      # notes MIDI ; 45 : la à 110 Hz
const CHORD := {A = [57, 60, 64, 70], F = [57, 60, 65, 69], D = [57, 62, 65, 69], E = [56, 58, 64, 68], C = [55, 60, 64, 67], G = [55, 58, 62, 67]}
## Mélodie d'origine : pas, note, durée en pas. Les si (71) sont déjà bémolisés (70).
const LEAD := [[0, 76, 6], [8, 74, 2], [10, 72, 4], [16, 70, 10], [32, 72, 6], [40, 69, 6], [48, 65, 4], [52, 67, 4], [56, 69, 8],
	[64, 77, 6], [72, 76, 2], [74, 74, 6], [80, 69, 10], [96, 70, 6], [104, 76, 4], [108, 74, 4], [112, 68, 12],
	[128, 81, 4], [132, 79, 2], [134, 76, 8], [144, 76, 2], [146, 74, 2], [148, 72, 10], [160, 79, 6], [168, 76, 6],
	[176, 74, 4], [180, 70, 4], [184, 67, 6], [192, 69, 4], [196, 72, 4], [200, 77, 8], [208, 76, 4], [212, 74, 8],
	[224, 70, 6], [232, 68, 4], [236, 70, 4], [240, 69, 12]]

var out: Array[PackedFloat32Array] = []

func _initialize() -> void:
	seed(1997)
	for i in 5: out.append(PackedFloat32Array())
	var group := WorkerThreadPool.add_group_task(_render, 5)
	WorkerThreadPool.wait_for_group_task_completion(group)
	for i in 5:
		var peak := 0.0; var power := 0.0
		for v in out[i]: peak = maxf(peak, absf(v)); power += v * v
		print("%-6s crete %.3f  niveau moyen %.4f" % [STEMS[i], peak, sqrt(power / N)])
		var s := Synth.to_stream(out[i])
		s.save_to_wav("res://music/fight/%s.wav" % STEMS[i])
	quit()

func _render(i: int) -> void:
	var b := PackedFloat32Array(); b.resize(N)
	match i:
		0: b = _bass(b)
		1: b = _echo(_arp(b), .30)
		2: b = _echo(_lead(b), .45)
		3: b = _drums(b)
		4: b = _echo(_dread(b), .30)
	out[i] = b

static func hz(midi: float) -> float: return 440 * pow(2, (midi - 69) / 12)

## Dents de scie filtrées. cut : ouverture du filtre, en hertz, au début puis à la fin. bend : glissé final, en demi-tons.
static func saw(b: PackedFloat32Array, at: float, f: float, d: float, g: float, cut0: float, cut1: float, bend := 0.0, gate := false) -> PackedFloat32Array:
	var n := int(d * STEP); var o := int(at * STEP)
	var p := randf(); var y := 0.0; var z := 0.0
	var k := 0.0; var h := f; var a := 0.0
	for i in n:
		if i % 32 == 0:
			var t := float(i) / n
			k = 1 - exp(-TAU * lerpf(cut0, cut1, t) / RATE)
			h = f * pow(2, bend * smoothstep(.62, 1.0, t) / 12)
			a = minf(1, i / 250.0) * minf(1, (n - i) / 900.0) * (1 - .45 * t)
			if gate and i % STEP > STEP * .62: a *= .12
		var x := 2 * p - 1 - Synth._blep(p, h / RATE)
		y += k * (x - y); z += k * (y - z)
		b[(o + i) % N] += z * g * a
		p += h / RATE
		if p >= 1: p -= 1
	return b

## Onde carrée étroite, sèche et nasillarde.
static func pulse(b: PackedFloat32Array, at: float, f: float, d: float, g: float, width: float) -> PackedFloat32Array:
	var n := int(d * STEP); var o := int(at * STEP)
	var p := 0.0; var s := f / RATE
	for i in n:
		var q := p + width
		if q >= 1: q -= 1
		var x := (2 * p - Synth._blep(p, s)) - (2 * q - Synth._blep(q, s)) + 2 * width
		b[(o + i) % N] += x * g * (1 - floorf(7.0 * i / n) / 7)
		p += s
		if p >= 1: p -= 1
	return b

static func sine(b: PackedFloat32Array, at: float, f0: float, f1: float, d: float, g: float, attack: float, fall: float) -> PackedFloat32Array:
	var n := int(d * STEP); var o := int(at * STEP); var p := 0.0
	for i in n:
		var t := float(i) / n
		b[(o + i) % N] += sin(p * TAU) * g * minf(1, t / attack) * pow(1 - t, fall)
		p += f0 * pow(f1 / f0, t) / RATE
		if p >= 1: p -= 1
	return b

static func hiss(b: PackedFloat32Array, at: float, d: float, g: float, f0: float, f1: float, q := 1.0) -> PackedFloat32Array:
	var n := int(d * STEP); var o := int(at * STEP)
	var x1 := 0.0; var x2 := 0.0; var y1 := 0.0; var y2 := 0.0; var k := 0.0; var c := 0.0
	for i in n:
		var t := float(i) / n
		if i % 32 == 0: var w := TAU * f0 * pow(f1 / f0, t) / RATE; k = sin(w) / (2 * q); c = cos(w)
		var x := randf() * 2 - 1
		var y := (k * (x - x2) + 2 * c * y1 - (1 - k) * y2) / (1 + k)
		x2 = x1; x1 = x; y2 = y1; y1 = y
		b[(o + i) % N] += y * g * pow(1 - t, 2)
	return b

static func _echo(b: PackedFloat32Array, wet: float) -> PackedFloat32Array:
	var dry := b.duplicate()
	for k in 4:
		var shift := 3 * STEP * (k + 1); var g := wet * pow(.42, k)
		for i in N: b[i] += dry[posmod(i - shift, N)] * g
	return b

static func _bass(b: PackedFloat32Array) -> PackedFloat32Array:
	for bar in 16:
		var r: int = ROOT[BASS[bar]]
		for s: int in [0, 2, 3, 6, 8, 10, 11, 14]:
			var m := r + (1 if s == 14 else 0)                    # le demi-ton qui frotte
			var accent := 1.0 if s % 8 == 0 else .72
			b = saw(b, bar * 16 + s, hz(m), 1.5 if s % 8 else 1.9, .52 * accent, 900, 160)
			b = saw(b, bar * 16 + s, hz(m) * 1.006, 1.4, .30 * accent, 1500, 220)
			b = sine(b, bar * 16 + s, hz(m), hz(m), 1.7, .20 * accent, .03, .8)
	return b

static func _arp(b: PackedFloat32Array) -> PackedFloat32Array:
	for bar in 16:
		var c: Array = CHORD[BASS[bar]]
		for i in 8:
			var m: int = c[[0, 2, 1, 3, 2, 0, 3, 1][i]]
			b = pulse(b, bar * 16 + i * 2, hz(m), 1.2, .062 if i in [0, 3, 6] else .036, .125)
		if bar % 4 == 3:                                          # trémolo à un demi-ton d'écart, comme des cordes
			for i in 16:
				b = saw(b, bar * 16 + i, hz(c[3]), .85, .05 + .006 * i, 1400, 2600)
				b = saw(b, bar * 16 + i, hz(c[3] + 1), .85, .035 + .005 * i, 1400, 2600)
	return b

static func _lead(b: PackedFloat32Array) -> PackedFloat32Array:
	for n: Array in LEAD:
		var f := hz(n[1] - 12)
		var long: bool = n[2] > 5
		b = saw(b, n[0], f, n[2] * .95, .28, 3000, 900, -1.0 if long else 0.0, long)
		b = saw(b, n[0], f * 1.009, n[2] * .95, .22, 2400, 800, -1.0 if long else 0.0, long)
		b = pulse(b, n[0], f * 2, n[2] * .6, .022, .25)
	return b

static func _drums(b: PackedFloat32Array) -> PackedFloat32Array:
	for bar in 16:
		var o := bar * 16
		for half in 2:                                            # le cœur : deux coups, une pause. La lampe bat avec lui.
			b = sine(b, o + half * 8, 165, 43, 1.7, .62, .004, 1.6)
			b = sine(b, o + half * 8 + 2, 130, 40, 1.6, .42, .004, 1.8)
		for s: int in [4, 12]:
			b = hiss(b, o + s, 1.6, .85, 2300, 900, .6)
			b = sine(b, o + s, 210, 120, .7, .16, .01, 1.5)
		for s in 16: if s % 2 == 1 or bar >= 8: b = hiss(b, o + s, .35, .34 if s % 4 == 3 else .17, 7800, 6000, .9)
		if bar % 2 == 1:                                          # tôle frappée
			for k: Array in [[523, .05], [741, .04], [1187, .03], [1733, .02]]: b = sine(b, o + 14, k[0], k[0] * .985, 3.0, k[1], .002, 2.4)
	return b

static func _dread(b: PackedFloat32Array) -> PackedFloat32Array:
	for half in 2:                                                # bourdon : deux notes presque égales, qui battent
		for f: float in [55.0, 55.7, 58.27, 82.4]:
			b = saw(b, half * 128, f, 128, .16 if f < 58 else .07, 130 if half else 220, 420 if half else 150)
	for k: Array in [[24, 75, 76, 26], [88, 70, 75, 26], [152, 76, 70, 30], [216, 75, 82, 36]]:      # sirène
		b = sine(b, k[0], hz(k[1]), hz(k[2]), k[3], .050, .55, 1.0)
		b = sine(b, k[0], hz(k[1]) * 1.012, hz(k[2]) * 1.006, k[3], .038, .55, 1.0)
	for at in [0, 64, 128, 192]:                                  # cloche fêlée : la et si bémol ensemble
		for p: Array in [[220, .09], [233.1, .06], [527, .045], [811, .03], [1243, .018]]: b = sine(b, at, p[0], p[0] * .997, 30, p[1], .0006, 2.6)
	for at in [112, 240]:                                         # souffle à l'envers qui annonce la reprise
		var n := 16 * STEP; var y := 0.0
		for i in n:
			var t := float(i) / n
			y += (.02 + .22 * t * t) * (randf() * 2 - 1 - y)
			b[(at * STEP + i) % N] += y * .30 * t * t * t
	return b
