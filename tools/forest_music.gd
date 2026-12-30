extends "night_music.gd"
## Écrit la musique de la forêt, game/music/forest/*.wav : godot --headless --path game -s "$PWD/tools/forest_music.gd"
##
## Le même thème, même tempo, même longueur que le jour et la nuit, joué par un petit ensemble, en stéréo : contrebasse pincée,
## cordes tenues et oiseaux (bass), harpe (arp), flûte et clarinette (lead), tambour sur cadre et grelots (hat). Cordes pincées
## par modèle physique (Karplus-Strong), instruments à vent avec leur souffle, et une vraie réverbération.

var folder := "forest"
var loud := [.096, .032, .048, .0090]
const ROOM := [.20, .34, .34, .16]                                # part de réverbération
const LINES := [1557, 1777, 2003, 2269, 2593, 2857, 3109, 3491]   # échos premiers entre eux
var right: Array[PackedFloat32Array] = []

func _initialize() -> void:
	seed(1997)
	for i in 4: out.append(PackedFloat32Array()); right.append(PackedFloat32Array())
	DirAccess.make_dir_recursive_absolute("res://music/" + folder)
	var group := WorkerThreadPool.add_group_task(_render, 4)
	WorkerThreadPool.wait_for_group_task_completion(group)
	quit()

func _render(i: int) -> void:
	var l := PackedFloat32Array(); l.resize(N)
	var r := PackedFloat32Array(); r.resize(N)
	match i:
		0: _ground(l, r)
		1: _harp(l, r)
		2: _winds(l, r)
		3: _drum(l, r)
	_reverb(l, r, ROOM[i])
	var power := 0.0; var peak := 0.0
	for k in N: power += l[k] * l[k] + r[k] * r[k]
	var g: float = loud[i] / sqrt(power / N / 2)
	var d := PackedByteArray(); d.resize(N * 4)
	for k in N:
		var a := .40 * tanh(l[k] * g / .40); var b := .40 * tanh(r[k] * g / .40)      # les attaques s'arrondissent au lieu de claquer
		peak = maxf(peak, maxf(absf(a), absf(b)))
		d.encode_s16(k * 4, int(clampf(a, -1, 1) * 32767)); d.encode_s16(k * 4 + 2, int(clampf(b, -1, 1) * 32767))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = RATE; s.stereo = true; s.data = d
	s.save_to_wav("res://music/%s/%s.wav" % [folder, STEMS[i]])
	print("%-6s crete %.3f" % [STEMS[i], peak])

## Corde pincée : une impulsion douce tourne dans une boucle de la longueur de la note et s'y éteint, l'aigu d'abord.
static func pluck(l: PackedFloat32Array, r: PackedFloat32Array, at: float, f: float, seconds: float, g: float, pan: float, soft: float) -> void:
	var period := RATE / f - .5
	var n := int(period); var frac := period - n
	var c := (1 - frac) / (1 + frac)                              # accord fin, entre deux échantillons
	var ring := PackedFloat32Array(); ring.resize(n)
	var y := 0.0; var sum := 0.0
	var w := 0.0
	@warning_ignore("integer_division")
	var join := n / 3                                             # la boucle se referme sans marche, sinon chaque tour claque
	for i in n * 2 + join:
		y += soft * (randf() * 2 - 1 - y); w += soft * (y - w)
		if i >= n * 2: ring[i - n * 2] = lerpf(w, ring[i - n * 2], float(i - n * 2) / join)
		elif i >= n: ring[i - n] = w
	for v in ring: sum += v
	var top := .0001
	for i in n: ring[i] -= sum / n; top = maxf(top, absf(ring[i]))
	for i in n: ring[i] *= g / top
	var loss := pow(.001, 1.0 / (f * seconds))                    # silence au bout de « seconds »
	var o := int(at * STEP); var p := 0
	var last := ring[n - 1]; var x1 := last; var y1 := last       # la corde tourne déjà : pas de marche au premier tour
	var gl := cos((pan + 1) * PI / 4); var gr := sin((pan + 1) * PI / 4)
	var total := int(seconds * RATE)
	for i in total:
		var x := ring[p]
		var v := (x + last) * .5 * loss
		last = x
		var a := c * v + x1 - c * y1
		x1 = v; y1 = a
		ring[p] = a
		p += 1
		if p == n: p = 0
		var k := (o + i) % N
		var e := x * minf(1, (total - i) / 2000.0) * minf(1, i / 90.0)      # le doigt, pas un clic
		l[k] += e * gl; r[k] += e * gr

## Une période d'onde, lue en boucle : un timbre riche pour le prix d'une lecture.
static func table(parts: Array) -> PackedFloat32Array:
	var t := PackedFloat32Array(); t.resize(1025)
	for i in 1025: for h in parts.size(): t[i] += sin(TAU * i / 1024.0 * (h + 1)) * parts[h]
	return t

## Son tenu. breath : souffle ; slide : la note arrive d'un peu plus bas ; vib : vibrato, qui vient avec le temps.
static func hold(l: PackedFloat32Array, r: PackedFloat32Array, at: float, f: float, d: float, g: float, pan: float, attack: float, release: float, t: PackedFloat32Array, vib := 0.0, breath := 0.0, slide := 0.0) -> void:
	var n := int((d + release) * STEP); var o := int(at * STEP); var p := randf() * 1024; var turn := randf()
	var gl := cos((pan + 1) * PI / 4) * g; var gr := sin((pan + 1) * PI / 4) * g
	var y := 0.0; var z := 0.0; var a := 0.0; var df := f
	var cut := minf(.5, TAU * f * 2 / RATE)
	for i in n:
		if i % 32 == 0:
			var s := i / STEP
			a = smoothstep(0, attack, s) * (1 - smoothstep(d, d + release, s)) * (1 + .10 * sin(TAU * (.21 * s / 6 + turn)))
			df = f * (1 - slide * exp(-s * 3)) * (1 + vib * sin(TAU * (4.9 * i / RATE + turn)) * smoothstep(1.2, 5, s))
		var k := int(p); var x := lerpf(t[k], t[k + 1], p - k)
		p += df * 1024 / RATE
		if p >= 1024: p -= 1024
		if breath > 0:
			y += cut * (randf() * 2 - 1 - y); z += cut * .5 * (y - z)
			x += (y - z) * breath
		var q := (o + i) % N
		l[q] += x * a * gl; r[q] += x * a * gr

func _ground(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	var body := table([1.0, .42, .10, .04])
	var bow := table(range(1, 13).map(func(h: int) -> float: return 1.0 / h * exp(-h * .28)))
	for bar in 16:
		var root: int = ROOT[BASS[bar]]
		for k: Array in [[0, 0, 1.0], [6, 0, .55], [8, 7, .7], [13, 12, .5]]: pluck(l, r, bar * 16 + k[0], hz(root + k[1] - (12 if root > 45 else 0)), 2.4, k[2] * .55, -.12, .05)
		for k: Array in [[0, 0, 1.0], [6, 0, .45], [8, 7, .6], [13, 12, .4]]: hold(l, r, bar * 16 + k[0], hz(root + k[1] - (12 if root > 45 else 0)), .6, k[2] * .62, -.06, .10, 3.2, body)      # le corps de la contrebasse
		var c: Array = CHORD[BASS[bar]]
		for m in c.size():                                        # cordes : trois archets par note, un peu désaccordés, étalés
			for v in 3: hold(l, r, bar * 16 - 1.5, hz(c[m]) * [1.0, 1.0035, .9962][v], 14.5, .050, [-.7, .1, .75][(m + v) % 3], 5, 6, bow, .003)
			if m == 3: hold(l, r, bar * 16 - 1, hz(c[m] + 12), 14, .022, .4, 6, 6, bow, .004)
	for b: Array in [[21, -.7], [54, .6], [87, .2], [118, -.5], [150, .8], [183, -.2], [214, .5], [246, -.8]]: _bird(l, r, b[0], b[1])

func _bird(l: PackedFloat32Array, r: PackedFloat32Array, at: float, pan: float) -> void:
	var base := randf_range(2300, 3400)
	var o := int(at * STEP)
	for k in 2 + randi() % 4:
		var n := int(randf_range(.045, .10) * RATE); var a := base * randf_range(.92, 1.25); var b := a * randf_range(.72, 1.35); var p := 0.0
		for i in n:
			var t := float(i) / n
			var x := sin(p) * sin(PI * t) * .030
			p += TAU * lerpf(a, b, t * t) / RATE
			l[(o + i) % N] += x * (1 - pan) * .5; r[(o + i) % N] += x * (1 + pan) * .5
		o += n + int(randf_range(.03, .09) * RATE)

## Harpe : l'accord monte puis redescend en doubles croches, la première note de chaque temps chante.
func _harp(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	for bar in 16:
		var c: Array = CHORD[BASS[bar]]
		var notes := [c[0], c[1], c[2], c[3], c[1] + 12, c[2] + 12, c[3] + 12, c[2] + 12]
		var walk := [0, 2, 3, 4, 5, 6, 5, 4, 3, 5, 6, 7, 6, 4, 3, 2] if bar % 2 == 0 else [0, 1, 3, 4, 6, 5, 4, 3, 2, 4, 5, 6, 5, 4, 2, 1]
		for s in 16:
			if s in [1, 9] and bar % 4 != 3: continue             # elle respire
			var m: int = notes[walk[s]]
			pluck(l, r, bar * 16 + s + randf_range(-.05, .06), hz(m), 2.2, (1.0 if s % 4 == 0 else .62) * randf_range(.88, 1.08), clampf((m - 66) / 16.0, -.8, .8), .30)
		if bar % 4 == 3:                                          # un glissando mène à la phrase suivante
			for k in 7: pluck(l, r, bar * 16 + 12.6 + k * .48, hz([57, 59, 60, 64, 67, 71, 72][k] + 12), 1.6, .30 + k * .05, -.6 + k * .2, .5)

func _winds(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	var flute := table([1.0, .34, .16, .05, .03])
	var reed := table([1.0, .05, .52, .04, .26, .03, .11, .02, .05])
	for i in LEAD.size():
		var n: Array = LEAD[i]
		hold(l, r, n[0], hz(n[1]), n[2] * .94, .50, .18, .35, 1.1, flute, .0065, .85, .030 if n[2] >= 6 else .012)
		if n[2] >= 8: hold(l, r, n[0] - .55, hz(n[1] + 2), .35, .26, .18, .15, .25, flute, 0, .8)      # petite note
	for bar in range(1, 16, 2):                                   # la clarinette répond, une tierce ou une sixte plus bas
		var c: Array = CHORD[BASS[bar]]
		hold(l, r, bar * 16 + 2, hz(c[2]), 5, .17, -.45, .9, 1.5, reed, .003, .12, .01)
		hold(l, r, bar * 16 + 8, hz(c[1]), 6.5, .17, -.45, .9, 2.0, reed, .003, .12, .01)

func _drum(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	for bar in 16:
		for k: Array in [[0, 1.0, 92], [6, .45, 118], [8, .30, 150], [10, .8, 92], [14, .40, 126]] + ([[15, .35, 140]] if bar % 4 == 3 else []):
			var o := int((bar * 16 + k[0]) * STEP); var p := 0.0; var y := 0.0
			for i in int(.42 * RATE):
				var t := float(i) / RATE
				y += .10 * (randf() * 2 - 1 - y)
				var x: float = k[1] * (sin(p) * exp(-t * 11) * .9 + y * exp(-t * 60) * 1.6)
				p += TAU * k[2] * (1 + .5 * exp(-t * 45)) / RATE
				l[(o + i) % N] += x * .72; r[(o + i) % N] += x * .60
	for s in 256:                                                 # grelots, à peine
		var g := .16 if s % 4 == 2 else .07 if s % 2 == 0 else .035
		var o := int((s + randf_range(-.04, .04)) * STEP) + N; var y := 0.0; var z := 0.0
		for i in int(.07 * RATE):
			var x := randf() * 2 - 1
			y += .75 * (x - y); z += .35 * (y - z)
			var e := (y - z) * g * smoothstep(0, 1, i / 500.0) * exp(-i / 900.0)
			l[(o + i) % N] += e * .5; r[(o + i) % N] += e

## Réverbération : huit échos qui se nourrissent l'un l'autre et perdent leur aigu. Les 4 dernières secondes la préparent,
## pour que la boucle se referme sans trou.
static func _reverb(l: PackedFloat32Array, r: PackedFloat32Array, wet: float) -> void:
	var lines: Array[PackedFloat32Array] = []
	for n: int in LINES: var b := PackedFloat32Array(); b.resize(n); lines.append(b)
	var at := PackedInt32Array(); at.resize(8)
	var low := PackedFloat32Array(); low.resize(8)
	var gain := PackedFloat32Array()
	for n: int in LINES: gain.append(pow(.001, n / (2.3 * RATE)))
	var wl := PackedFloat32Array(); wl.resize(N)
	var wr := PackedFloat32Array(); wr.resize(N)
	for i in range(-4 * RATE, N):
		var k := i if i >= 0 else i + N
		var sum := 0.0; var a := 0.0; var b := 0.0
		for j in 8:
			low[j] += .42 * (lines[j][at[j]] - low[j])
			sum += low[j]
			if j % 2: b += low[j]
			else: a += low[j]
		sum *= .25
		for j in 8:
			lines[j][at[j]] = (l[k] if j % 2 == 0 else r[k]) * .5 + (low[j] - sum) * gain[j]
			at[j] += 1
			if at[j] == LINES[j]: at[j] = 0
		if i >= 0: wl[k] = a; wr[k] = b
	for i in N: l[i] += wl[i] * wet; r[i] += wr[i] * wet
