extends "desk_music.gd"
## Écrit la musique du menu et de l'installation, game/music/setup/*.wav : godot --headless --path game -s "$PWD/tools/setup_music.gd"
##
## Une musique d'attente, avant que tout commence : les accords et la mélodie du bureau, presque immobiles. Basse ronde et
## tenue (bass), piano électrique lent (arp), clochettes pour la mélodie (lead), et une nappe (hat). Aucun coup régulier [D].

func _init() -> void: folder = "setup"; loud = [.060, .034, .030, .030]

func _ground(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	var body := table([1.0, .22, .05])
	for bar in 16:
		var root: int = ROOT[HOUSE[bar]]
		if root > 45: root -= 12
		hold(l, r, bar * 16, hz(root), 11, .5, 0, .8, 5, body)
		hold(l, r, bar * 16 + 10, hz(root + (7 if root < 43 else -5)), 4, .22, .05, 1.2, 3, body)

## Piano électrique : l'accord s'ouvre note après note, puis reste.
func _harp(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	for bar in 16:
		var c := chord(HOUSE[bar])
		for k: Array in [[0, c[0], 1.0], [2, c[1], .7], [4, c[2], .75], [7, c[3], .6], [10, c[1] + 12, .5], [12, c[2], .4]]:
			mallet(l, r, bar * 16 + k[0] + randf_range(-.04, .10), hz(k[1]), 3.4, k[2] * randf_range(.9, 1.05), clampf((k[1] - 64) / 14.0, -.6, .6), .22)

func _winds(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	for i in LEAD.size():
		var n: Array = LEAD[i]
		var m: int = TUNE.get(n[1], n[1]) if n[0] < 240 else 72
		mallet(l, r, n[0], hz(m + 12), clampf(n[2] * .34, 1.2, 3.6), .40, .15, .12)
		mallet(l, r, n[0] + 3, hz(m + 12), 1.6, .10, -.55, .12)      # un écho, de l'autre côté

func _drum(l: PackedFloat32Array, r: PackedFloat32Array) -> void:
	var air := table([1.0, .30, .14, .05])
	for bar in 16:
		var c := chord(HOUSE[bar])
		for m in c.size(): for v in 2: hold(l, r, bar * 16 - 2, hz(c[m]) * [1.0, 1.004][v], 15, .07, [-.6, .6][(m + v) % 2], 6, 7, air, .002)
