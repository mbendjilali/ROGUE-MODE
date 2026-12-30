extends "forest_music.gd"
## Écrit la musique du bureau docile, game/music/desk/*.wav : godot --headless --path game -s "$PWD/tools/desk_music.gd"
##
## La même mélodie, même tempo, même longueur que le thème, mais posée sur des accords majeurs : une musique d'accueil,
## un peu trop aimable. Basse pincée et accords à contretemps (bass), boîte à musique (arp), vibraphone (lead), et
## l'horloge du bureau, tic, tac (hat). Quand ROGUE se fâche, sound.gd passe au thème : les mêmes notes deviennent tristes.

const HOUSE := ["C", "G", "F", "F", "D", "F", "G", "G", "C", "A", "C", "G", "F", "G", "G", "C"]
const TUNE := {68: 67}                   # le sol dièse du thème appartient au mode mineur
const MALLET := [1.0, .02, .03, .22, .0, .0, .0, .0, .05]

func _init() -> void: folder = "desk"; loud = [.080, .026, .046, .0080]

static func chord(c: String) -> Array: return [57, 60, 64, 67] if c == "A" else CHORD[c]

## Lame frappée : la note pleine reste, ses harmoniques s'éteignent vite ; un moulin la fait trembler.
static func mallet(l: PackedFloat32Array, r: PackedFloat32Array, at: float, f: float, seconds: float, g: float, pan: float, shake: float) -> void:
	var o := int(at * STEP); var n := int(seconds * RATE)
	var gl := cos((pan + 1) * PI / 4) * g; var gr := sin((pan + 1) * PI / 4) * g
	for i in n:
		var t := float(i) / RATE
		var x := 0.0
		for h in [0, 3, 8]: x += sin(TAU * f * (h + 1) * t) * MALLET[h] * exp(-t * [1.0, 5.0, 16.0][int(h > 0) + int(h > 3)] * 3 / seconds)
		x *= minf(1, i / 60.0) * minf(1, (n - i) / 2000.0) * (1 - shake * (.5 + .5 * sin(TAU * 4.6 * t)))
		l[(o + i) % N] += x * gl; r[(o + i) % N] += x * gr

func _ground(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	var body := table([1.0, .30, .06])
	for bar in 16:
		var root: int = ROOT[HOUSE[bar]]
		if root > 45: root -= 12
		for k: Array in [[0, 0, 1.0], [8, 7 if root < 43 else -5, .8]]:
			pluck(l, r, bar * 16 + k[0], hz(root + k[1]), 1.6, k[2] * .5, -.1, .06)
			hold(l, r, bar * 16 + k[0], hz(root + k[1]), 2.2, k[2] * .5, -.05, .03, 1.6, body)
		for s: int in [4, 12]:           # l'accord répond sur les temps faibles
			for m: int in chord(HOUSE[bar]).slice(1): mallet(l, r, bar * 16 + s, hz(m), .7, .13, .25, 0)

## Boîte à musique : elle tourne sans jamais respirer.
func _harp(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	for bar in 16:
		var c := chord(HOUSE[bar])
		var up := [c[1] + 12, c[2] + 12, c[3] + 12, c[2] + 12, c[1] + 24, c[3] + 12, c[2] + 12, c[3] + 12]
		for s in 8:
			mallet(l, r, bar * 16 + s * 2 + randf_range(-.03, .03), hz(up[s]), 1.1, (.9 if s % 4 == 0 else .55) * randf_range(.9, 1.06), -.35 + s * .1, 0)

func _winds(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	for i in LEAD.size():
		var n: Array = LEAD[i]
		var m: int = TUNE.get(n[1], n[1]) if n[0] < 240 else 72      # et la phrase finit sur do
		mallet(l, r, n[0], hz(m), clampf(n[2] * .30, .9, 3.2), .5, .1, .28)
		if n[2] >= 6: mallet(l, r, n[0] + .12, hz(m - 12), clampf(n[2] * .28, .9, 2.8), .16, -.2, .28)

func _drum(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	for s in 64:                         # l'horloge
		var o := int(s * 4 * STEP); var y := 0.0; var f := 2100.0 if s % 2 == 0 else 1650.0
		for i in int(.05 * RATE):
			var t := float(i) / RATE
			y += .5 * (randf() * 2 - 1 - y)
			var x := (sin(TAU * f * t) * .6 + y * .5) * exp(-t * 130) * minf(1, i / 20.0)
			l[(o + i) % N] += x * .5; r[(o + i) % N] += x * .8
	for s in 128:                        # un petit œuf secoué
		if s % 2 == 0: continue
		var o := int((s * 2 + randf_range(-.05, .05)) * STEP); var y := 0.0
		for i in int(.05 * RATE):
			var v := randf() * 2 - 1
			y += .55 * (v - y)
			var e := (v - y) * .11 * smoothstep(0, 1, i / 600.0) * exp(-i / 700.0)
			l[(o + i) % N] += e; r[(o + i) % N] += e * .6
