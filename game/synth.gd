class_name Synth
## Fabrique les bruitages : des notes qui glissent et des souffles filtrés, écrits dans un tampon puis convertis en son.

const RATE := 44100
enum { SQUARE, SAW, TRIANGLE }

static func buffer(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE) + 1)
	return b

## Note de f à to hertz, de volume g jusqu'au silence, à partir de l'instant at.
static func beep(b: PackedFloat32Array, at: float, f: float, d := .12, shape := SQUARE, g := .04, to := 0.0) -> void:
	var n := int(d * RATE)
	var o := int(at * RATE)
	var df := pow((to if to > 0 else f) / f, 1.0 / n)
	var dg := pow(1e-4 / g, 1.0 / n)
	var p := 0.0
	for i in mini(n, b.size() - o):
		b[o + i] += wave(p, f / RATE, shape) * g
		p = fposmod(p + f / RATE, 1.0)
		f *= df; g *= dg

## Une période d'onde ; les angles sont adoucis (polyBLEP) pour ne pas grésiller dans l'aigu.
static func wave(p: float, step: float, shape: int) -> float:
	match shape:
		TRIANGLE: return 1 - 4 * absf(fposmod(p + .25, 1.0) - .5)
		SAW: return .848 * (2 * p - 1 - _blep(p, step))
	return .848 * ((1.0 if p < .5 else -1.0) + _blep(p, step) - _blep(fposmod(p + .5, 1.0), step))

static func _blep(p: float, step: float) -> float:
	if p < step: p /= step; return 2 * p - p * p - 1
	if p > 1 - step: p = (p - 1) / step; return p * p + 2 * p + 1
	return 0.0

## Bruit passé dans un filtre passe-bande qui glisse de f0 à f1.
static func breath(b: PackedFloat32Array, at: float, d: float, f0: float, f1: float, g: float, q := 1.0) -> void:
	var n := int(d * RATE)
	var o := int(at * RATE)
	var dg := pow(.0008 / g, 1.0 / n)
	var x1 := 0.0; var x2 := 0.0; var y1 := 0.0; var y2 := 0.0
	var a0 := 1.0; var a1 := 0.0; var a2 := 0.0; var k := 0.0
	for i in mini(n, b.size() - o):
		if i % 32 == 0:
			var w := TAU * f0 * pow(f1 / f0, float(i) / n) / RATE
			k = sin(w) / (2 * q)
			a0 = 1 + k; a1 = -2 * cos(w); a2 = 1 - k
		var x := randf() * 2 - 1
		var y := (k * (x - x2) - a1 * y1 - a2 * y2) / a0
		x2 = x1; x1 = x; y2 = y1; y1 = y
		b[o + i] += y * g
		g *= dg

## Note dont le volume descend par marches, comme sur une vieille puce. wobble : léger vibrato.
static func chip_note(b: PackedFloat32Array, at: float, f: float, d: float, wobble := false) -> void:
	var o := int(at * RATE)
	var n := int(d * RATE)
	var p := 0.0
	for i in mini(n, b.size() - o):
		var t := float(i) / RATE
		var h := f
		if wobble and t >= .15: h = f * (1 + .007 * (1 if int(t / .05) % 4 < 2 else -1))
		b[o + i] += wave(p, h / RATE, SQUARE) * .055 * (1 - floorf(8.0 * i / n) / 8)
		p = fposmod(p + h / RATE, 1.0)

static func to_stream(b: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var d := PackedByteArray()
	d.resize(b.size() * 2)
	for i in b.size(): d.encode_s16(i * 2, int(clampf(b[i], -1, 1) * 32767))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = d
	if loop: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = b.size()
	return s

## Tous les bruitages du jeu. Chaque nom correspond à un signal `noise` de world.gd ou fight.gd.
static func all() -> Dictionary:
	var o := {}
	# la grande carte : un doute, l'alerte, le calme revenu, l'appel, un point d'arrêt
	var w := buffer(.5); for i in 2: beep(w, i * .13, 784 + 208 * i, .16, TRIANGLE, .16)
	o.spot = [to_stream(w)]
	w = buffer(1.3); breath(w, 0, .5, 300, 2600, .34, 2.0); beep(w, 0, 70, 1.1, SAW, .20, 42)
	for i in 3: beep(w, .10 + i * .15, 932, .13, SQUARE, .075, 880); beep(w, .10 + i * .15, 659, .13, SQUARE, .055, 622)
	o.alarm = [to_stream(w)]
	w = buffer(1.2); for i in 4: beep(w, i * .11, [880.0, 659.26, 523.25, 440.0][i], .5, TRIANGLE, .11)
	breath(w, 0, .7, 1800, 200, .10); o.lose = [to_stream(w)]
	w = buffer(.22); beep(w, 0, 660, .07, TRIANGLE, .13); beep(w, .06, 990, .13, TRIANGLE, .11); o.call = [to_stream(w)]
	w = buffer(.8); for i in 3: beep(w, i * .08, [523.25, 659.26, 1046.5][i], .45, TRIANGLE, .10)
	o.save = [to_stream(w)]
	w = buffer(1.6)                      # un programme s'arrête : un moteur qui ralentit, puis son ventilateur
	beep(w, 0, 196, 1.3, SAW, .13, 27); beep(w, 0, 294, 1.0, SQUARE, .035, 41); breath(w, 0, 1.4, 2400, 120, .24, 1.6)
	for i in 4: beep(w, [.0, .10, .24, .46][i], [659.26, 523.25, 440.0, 329.63][i], .32, TRIANGLE, .08)
	o.stop = [to_stream(w)]
	w = buffer(.05); beep(w, 0, 1175, .04, TRIANGLE, .10); o.tick = [to_stream(w)]
	var b := buffer(.10); breath(b, 0, .05, 2600, 900, .22); beep(b, 0, 147, .09, SQUARE, .05, 220); o.window = [to_stream(b)]
	b = buffer(.23); breath(b, 0, .03, 5200, 3000, .16); beep(b, 0, 880, .05, SQUARE, .03, 1318); beep(b, 0, 110, .22, TRIANGLE, .12, 165); o.lamp = [to_stream(b)]
	b = buffer(.14); breath(b, 0, .07, 900, 180, .30); beep(b, 0, 110, .13, TRIANGLE, .20, 46); o.drop_window = [to_stream(b)]
	b = buffer(.07); breath(b, 0, .04, 1600, 800, .12); beep(b, 0, 220, .06, SQUARE, .025, 165); o.undo = [to_stream(b)]
	b = buffer(.20); beep(b, 0, 98, .07, SQUARE, .05); beep(b, .09, 92, .10, SQUARE, .05); o.locked = [to_stream(b)]
	b = buffer(.18); beep(b, .07, 392, .10, SQUARE, .028, 147); o.freeze = [to_stream(b)]
	b = buffer(.23); beep(b, 0, 1318, .06, SQUARE, .03); beep(b, .16, 1318, .06, SQUARE, .03); o.alert = [to_stream(b)]
	b = buffer(.26); beep(b, 0, 130, .25, SQUARE, .05, 70); o.empty = [to_stream(b)]
	b = buffer(.51); beep(b, 0, 190, .5, SAW, .05, 80); o.burn = [to_stream(b)]
	b = buffer(.41); beep(b, 0, 120, .4, SAW, .05, 50); o.melt = [to_stream(b)]
	b = buffer(.19); beep(b, 0, 420, .18, SQUARE, .03, 840); o.open = [to_stream(b)]
	b = buffer(.19); beep(b, 0, 240, .18, SQUARE, .03, 90); o.close = [to_stream(b)]
	b = buffer(1.0)                      # l'interrupteur, puis la nuit tombe ; le jour, elle remonte
	breath(b, 0, .025, 5200, 2600, .30); beep(b, 0, 1318, .03, SQUARE, .03); beep(b, .03, 440, .55, TRIANGLE, .15, 82)
	for i in 3: beep(b, .10 + i * .09, [659.3, 523.3, 440.0][i], .55, TRIANGLE, .045)
	o.night = [to_stream(_echo(b, .156, .35))]
	b = buffer(.7)
	breath(b, 0, .025, 5200, 3400, .30); beep(b, 0, 1760, .03, SQUARE, .03); beep(b, .02, 110, .30, TRIANGLE, .15, 330)
	for i in 3: beep(b, .05 + i * .05, [440.0, 554.4, 659.3][i], .28, SQUARE, .022)
	o.day = [to_stream(b)]
	o.step = []
	for n: float in [110, 130.8, 146.8, 164.8, 196, 220]:
		b = buffer(.07); beep(b, 0, n, .06, TRIANGLE, .13, n * .72); breath(b, 0, .035, 1500 + randf() * 1200, 600, .06, 2); o.step.append(to_stream(b))
	b = buffer(.5)                       # allumage du tube
	for i in b.size(): b[i] = (randf() * 2 - 1) * pow(1 - float(i) / b.size(), 2) * .06
	beep(b, 0, 60, .12, SQUARE, .05, 38); o.hiss = [to_stream(b)]
	b = buffer(1.05)                     # fin de niveau : la faille aspire tout, puis trois notes en la mineur
	breath(b, 0, .38, 3400, 140, .34, 1.2); beep(b, 0, 110, .55, TRIANGLE, .24, 30)
	chip_note(b, .22, 659.3, .10); chip_note(b, .34, 523.3, .10); chip_note(b, .46, 440, .55, true); o.swallow = [to_stream(b)]
	b = buffer(.75)                      # d'un lieu à l'autre : la faille aspire, sans la petite fanfare de fin
	breath(b, 0, .34, 3400, 140, .32, 1.2); beep(b, 0, 110, .5, TRIANGLE, .22, 30); breath(b, .36, .3, 200, 1500, .12, 1.4); o.passage = [to_stream(b)]
	b = buffer(1.6)                      # une faille cachée se montre : cinq notes qui montent sans se poser
	for i in 5: beep(b, i * .085, [587.3, 698.5, 880.0, 1108.7, 1396.9][i], .5, TRIANGLE, .075); beep(b, i * .085, [587.3, 698.5, 880.0, 1108.7, 1396.9][i] * 2, .18, SQUARE, .012)
	o.secret = [to_stream(_echo(b, .170, .42))]
	b = buffer(1.5)                      # la faille gardée se referme : un coup sourd, du verre, et la lampe qui meurt
	_kick(b, 0, 170, 30, .8, .60); breath(b, 0, .30, 5200, 300, .55); beep(b, .02, 392, .9, SAW, .07, 36); beep(b, .30, 1318, .05, SQUARE, .03, 660); beep(b, .52, 1318, .04, SQUARE, .02, 500)
	o.trap = [to_stream(b)]
	b = buffer(2.6)                      # un objet : quatre notes qui montent, et la dernière se pose en la majeur
	for i in 4: chip_note(b, i * .12, [659.3, 880.0, 1108.7, 1318.5][i], .16 if i < 3 else 1.1, i == 3); chip_note(b, i * .12, [440.0, 554.4, 659.3, 880.0][i], .16 if i < 3 else 1.1)
	for f: float in [220.0, 329.6, 554.4]: beep(b, .36, f, 1.5, TRIANGLE, .07)
	o.item = [to_stream(_echo(b, .180, .32))]
	_fight(o)
	return o

static func _fight(o: Dictionary) -> void:
	var b := buffer(.13); breath(b, 0, .12, 3800, 900, .30); o.slash = [to_stream(b)]
	b = buffer(.22); breath(b, 0, .2, 3000, 260, .45); beep(b, 0, 130, .18, TRIANGLE, .12, 55); o.slash_heavy = [to_stream(b)]
	b = buffer(.12); breath(b, 0, .05, 2400, 700, .35); beep(b, 0, 220, .10, SQUARE, .07, 70); o.hit = [to_stream(b)]
	b = buffer(.42); breath(b, 0, .3, 2600, 110, .40); beep(b, 0, 330, .4, SAW, .08, 38); o.kill = [to_stream(b)]
	b = buffer(.25); breath(b, 0, .04, 5200, 3000, .3); beep(b, 0, 1174, .2, SQUARE, .035); beep(b, 0, 1760, .24, TRIANGLE, .08); o.parry = [to_stream(b)]
	b = buffer(.6); breath(b, 0, .05, 6000, 3000, .4); beep(b, 0, 1318, .2, SQUARE, .04); beep(b, .06, 1760, .25, SQUARE, .04); beep(b, .12, 2637, .45, TRIANGLE, .10); o.parry_perfect = [to_stream(b)]
	b = buffer(.26); breath(b, 0, .22, 480, 3600, .36); beep(b, 0, 150, .16, TRIANGLE, .16, 48); o.rush = [to_stream(b)]
	b = buffer(.95)                      # frappe tournoyante : un coup sourd, une grande lame d'air, un accord qui claque
	_kick(b, 0, 230, 33, .55, .60); breath(b, 0, .10, 7000, 2200, .50); breath(b, .02, .48, 2600, 130, .60, .8)
	_chord(b, 0, [220.0, 329.6, 440.0, 659.3], .34, .040); o.smash = [to_stream(_scaled(_echo(b, .134, .25), .75))]
	b = buffer(.56); beep(b, 0, 196, .18, SQUARE, .035, 294); beep(b, .19, 294, .18, SQUARE, .035, 440); beep(b, .38, 440, .17, SQUARE, .04, 660); o.warn = [to_stream(b)]
	b = buffer(.46); breath(b, 0, .45, 420, 2400, .38); beep(b, 0, 70, .4, TRIANGLE, .18, 130); o.charge = [to_stream(b)]
	b = buffer(.36); breath(b, 0, .28, 2000, 90, .60); beep(b, 0, 95, .34, TRIANGLE, .32, 34); o.crash = [to_stream(b)]
	b = buffer(.14); beep(b, 0, 95, .13, TRIANGLE, .24, 45); o.thud = [to_stream(b)]
	b = buffer(.09); breath(b, 0, .08, 4600, 2600, .13, 2); o.scorch = [to_stream(b)]
	b = buffer(.34); breath(b, 0, .12, 1500, 200, .4); beep(b, 0, 175, .32, SAW, .09, 42); o.hurt = [to_stream(b)]
	b = buffer(.75); chip_note(b, 0, 440, .1); chip_note(b, .12, 523.3, .1); chip_note(b, .24, 659.3, .45, true); o.wave = [to_stream(b)]

	b = buffer(.7); breath(b, 0, .1, 5200, 1800, .5); breath(b, .06, .5, 2600, 300, .3); beep(b, 0, 520, .5, SAW, .07, 48); beep(b, .05, 1480, .12, SQUARE, .03, 620); o.shield_break = [to_stream(b)]
	b = buffer(.3); beep(b, 0, 587, .1, TRIANGLE, .10); beep(b, .09, 880, .2, TRIANGLE, .10); o.shield_back = [to_stream(b)]
	b = buffer(.75)                      # la lampe saute : un souffle à l'envers, puis l'œil se rouvre
	breath(b, 0, .30, 700, 5200, .30, 1.4); beep(b, 0, 330, .32, SAW, .07, 62); beep(b, .36, 73.4, .34, SAW, .13, 78); beep(b, .36, 1174, .10, SQUARE, .03, 1760); o.leap = [to_stream(b)]
	# le colisée : la foule, les pattes qui se lèvent, un coup de patte, et l'esquive réussie
	b = buffer(2.2)
	for i in 34: var f := randf_range(130, 460); beep(b, randf() * .55, f, randf_range(.5, 1.4), SAW, .016, f * randf_range(.85, 1.35))
	breath(b, 0, 2.0, 380, 620, .20, .8); breath(b, .18, 1.9, 620, 340, .42, .9); breath(b, .35, 1.5, 1500, 700, .10, 1.2); o.crowd = [to_stream(b)]
	b = buffer(.8); for i in 4: breath(b, i * .09, .03, 5200, 3200, .26); beep(b, i * .09, 233 + 62 * i, .06, SQUARE, .045)
	beep(b, .36, 98, .40, SAW, .11, 147); o.arm = [to_stream(b)]
	b = buffer(.22); breath(b, 0, .03, 7000, 2600, .40); beep(b, 0, 1480, .16, TRIANGLE, .10, 1180); beep(b, .005, 185, .10, SQUARE, .06, 92); o.pin = [to_stream(b)]
	b = buffer(.16); breath(b, 0, .07, 6200, 1300, .42); beep(b, 0, 260, .12, TRIANGLE, .20, 62); beep(b, 0, 1865, .05, SQUARE, .025, 1400); o.jab = [to_stream(b)]
	b = buffer(.6); breath(b, 0, .16, 900, 5200, .22); beep(b, .02, 1318.5, .20, TRIANGLE, .10); beep(b, .09, 1975.5, .45, TRIANGLE, .10); o.dare = [to_stream(b)]
	_super(o)
	b = buffer(1.3); breath(b, 0, 1.2, 160, 420, .5, 2); beep(b, 0, 55, 1.2, SAW, .16, 41); beep(b, 0, 58.3, 1.2, SAW, .16, 43); o.big = [to_stream(b)]
	b = buffer(.7); beep(b, 0, 98, .3, SAW, .11, 104); beep(b, .32, 98, .34, SAW, .13, 139); beep(b, .32, 208, .3, SQUARE, .03, 294); o.big_warn = [to_stream(b)]

## Le super-combo, en trois temps : la barre pleine s'annonce en la majeur, seule lumière dans une musique sombre ;
## la sélection aspire le son ; six coups montent la gamme ; puis tout explose.
static func _super(o: Dictionary) -> void:
	const SCALE := [440.0, 554.4, 659.3, 880.0, 1108.7, 1318.5]
	var b := buffer(1.5)
	for i in 4: beep(b, i * .055, SCALE[i], .16, SQUARE, .07)
	_chord(b, .22, [440.0, 659.3, 880.0, 1108.7], .85, .045)
	_kick(b, .22, 170, 52, .30, .42)
	o.ready = [to_stream(_echo(b, .134, .38))]
	b = buffer(.26)                      # aspiration : tout monte et enfle, puis se coupe net
	var n := int(.22 * RATE); var p := 0.0; var y := 0.0
	for i in n:
		var t := float(i) / n
		y += (.04 + .5 * t * t) * (randf() * 2 - 1 - y)
		p = fposmod(p + 110 * pow(12, t) / RATE, 1.0)
		b[i] += (y * .55 + wave(p, .01, SAW) * .16) * t * t
	beep(b, 0, 2637, .03, SQUARE, .06)
	o.super = [to_stream(b)]
	for i in 6:
		var k := 1 + i * .09
		b = buffer(.34)
		_kick(b, 0, 210 + i * 14, 58, .13, .46 * k)
		breath(b, 0, .07, 6000, 1500, .42 * k)
		beep(b, 0, SCALE[i], .30, SAW, .11 * k); beep(b, 0, SCALE[i] * 1.007, .30, SAW, .09 * k); beep(b, 0, SCALE[i] * 2, .16, SQUARE, .035 * k)
		o["super_hit_%d" % (i + 1)] = [to_stream(_scaled(b, .62))]
	b = buffer(2.3)
	_kick(b, 0, 190, 27, 1.25, .62)
	breath(b, 0, .09, 7000, 2500, .55); breath(b, 0, 1.1, 2600, 90, .75, .7)
	_chord(b, 0, [110.0, 220.0, 329.6, 440.0, 554.4, 659.3, 880.0], 1.25, .050)
	for i in 12: beep(b, .03 + i * .045 + randf() * .03, randf_range(2100, 5200), .13, TRIANGLE, .055 * (1 - i / 14.0))      # éclats
	o.super_end = [to_stream(_scaled(_echo(b, .134, .34), .70))]

static func _chord(b: PackedFloat32Array, at: float, notes: Array, d: float, g: float) -> void:
	for f: float in notes: beep(b, at, f, d, SAW, g); beep(b, at, f * 1.008, d, SAW, g * .8)

static func _kick(b: PackedFloat32Array, at: float, f0: float, f1: float, d: float, g: float) -> void:
	var n := int(d * RATE); var o := int(at * RATE); var p := 0.0
	for i in mini(n, b.size() - o):
		var t := float(i) / n
		b[o + i] += sin(p * TAU) * g * pow(1 - t, 1.5)
		p += lerpf(f1, f0, pow(1 - t, 5)) / RATE

static func _scaled(b: PackedFloat32Array, k: float) -> PackedFloat32Array:
	for i in b.size(): b[i] *= k
	return b

static func _echo(b: PackedFloat32Array, gap: float, wet: float) -> PackedFloat32Array:
	var d := int(gap * RATE)
	for i in range(d, b.size()): b[i] += b[i - d] * wet
	return b

## Frottement d'une fenêtre qu'on traîne : une seconde de bruit filtré, en boucle.
## Le public du colisée, qui ne se tait jamais : une rumeur, des voix, des sifflets. Tourne en boucle.
static func mob() -> AudioStreamWAV:
	var seconds := 6.0
	var long := buffer(seconds + .5)
	breath(long, 0, seconds + .5, 520, 520, 1e3, .7)
	var dg := pow(1e3 / .0008, 1.0 / int((seconds + .5) * RATE)); var g := .16e-3      # breath s'éteint : le volume est rétabli
	for i in long.size(): long[i] *= g * (1 + .35 * sin(TAU * i / RATE / 1.5) * sin(TAU * i / RATE / .55)); g *= dg
	for i in 240:
		var at := randf() * (seconds - .2); var f := randf_range(150, 520) * (2.0 if i % 9 == 0 else 1.0)
		beep(long, at, f, randf_range(.12, .5), SAW if i % 3 else TRIANGLE, randf_range(.006, .016), f * randf_range(.8, 1.4))
	for i in 7: var at := randf() * (seconds - .4); beep(long, at, 1900, .28, TRIANGLE, .010, 2700)
	var n := int(seconds * RATE); var b := long.slice(0, n); var join := int(.5 * RATE)
	for i in join: b[i] = lerpf(long[n + i], long[i], float(i) / join)
	for i in n: b[i] *= 1.7
	return to_stream(b, true)

static func rub() -> AudioStreamWAV:
	var long := buffer(1.1)
	breath(long, 0, 1.1, 700, 700, 1e3, .8)      # le volume est rétabli ci-dessous
	var dg := pow(1e3 / .0008, 1.0 / int(1.1 * RATE))
	var g := 1e-3
	for i in long.size(): long[i] *= g; g *= dg
	var b := long.slice(0, RATE)
	for i in 4410: b[i] = lerpf(long[RATE + i], long[i], i / 4410.0)
	return to_stream(b, true)
