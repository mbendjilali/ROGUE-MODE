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
	for i in 4:                          # le générique de B&Mo : les premières notes du thème, en plus gai, une par lettre
		w = buffer(.9); beep(w, 0, [659.26, 587.33, 523.25, 783.99][i], .8, TRIANGLE, .15); beep(w, 0, [1318.5, 1174.7, 1046.5, 1568.0][i], .3, TRIANGLE, .05)
		o["letter%d" % i] = [to_stream(w)]
	w = buffer(3.0)                      # et son accord
	for i in 5: beep(w, i * .045, [261.63, 392.0, 523.25, 659.26, 1046.5][i], 2.4, TRIANGLE, .085); beep(w, i * .045, [261.63, 392.0, 523.25, 659.26, 1046.5][i] * 1.003, 2.4, TRIANGLE, .045)
	o.hello = [to_stream(w)]
	w = buffer(.35); _kick(w, 0, 190, 62, .30, .42); o.bounce = [to_stream(w)]
	w = buffer(.14); beep(w, 0, 880, .05, TRIANGLE, .10); beep(w, .05, 1318.5, .07, TRIANGLE, .08); o.blink = [to_stream(w)]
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
	o.creak = []                          # un câble se tend sous elle : la même corde, pincée plus ou moins haut
	for f: float in [1.0, 1.12, .89]: b = buffer(.55); beep(b, 0, 130 * f, .5, TRIANGLE, .16, 174 * f); beep(b, .02, 392 * f, .3, SAW, .03, 523 * f); o.creak.append(to_stream(b))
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
	b = buffer(2.0)                      # ROGUE attaque : un blanc, le coup, puis son motif, quatre notes qui retombent
	_kick(b, .05, 190, 28, 1.3, .85); _drive(b, 2.6, .36); breath(b, .05, .10, 6200, 700, .50, .8); _metal(b, .055, 98, 1.6, .30); _metal(b, .065, 139, 1.2, .22)
	for i in 4:
		var f: float = [220.0, 233.1, 207.7, 155.6][i]; var at: float = .42 + i * .17; var d := .15 if i < 3 else .95
		beep(b, at, f, d, SAW, .16, f * (1.0 if i < 3 else .94)); beep(b, at, f / 2, d, SQUARE, .10); beep(b, at, f * 1.414, d, SQUARE, .045); _kick(b, at, 130, 40, .16, .32)
	o.shock = [to_stream(_drive(b, 1.3, .70))]
	b = buffer(2.6)                      # un objet : quatre notes qui montent, et la dernière se pose en la majeur
	for i in 4: chip_note(b, i * .12, [659.3, 880.0, 1108.7, 1318.5][i], .16 if i < 3 else 1.1, i == 3); chip_note(b, i * .12, [440.0, 554.4, 659.3, 880.0][i], .16 if i < 3 else 1.1)
	for f: float in [220.0, 329.6, 554.4]: beep(b, .36, f, 1.5, TRIANGLE, .07)
	o.item = [to_stream(_echo(b, .180, .32))]
	_fight(o)
	return o

static func _fight(o: Dictionary) -> void:
	var b := buffer(.13); breath(b, 0, .12, 3800, 900, .30); o.slash = [to_stream(b)]
	b = buffer(.22); breath(b, 0, .2, 3000, 260, .45); beep(b, 0, 130, .18, TRIANGLE, .12, 55); o.slash_heavy = [to_stream(b)]
	b = buffer(.20); breath(b, 0, .06, 7200, 2600, .42); beep(b, 0, 2100, .06, SAW, .10, 480); _metal(b, .012, 880, .17, .13); o.counter = [to_stream(b)]      # dans le dos, ou riposte : bref, aigu, métallique
	b = buffer(.42)                      # elle charge : une quinte qui monte et tremble de plus en plus vite
	var p := 0.0; var q := 0.0
	for i in b.size():
		var t := float(i) / b.size(); p = fposmod(p + 110 * pow(2, t * 1.6) / RATE, 1.0); q = fposmod(q + 165 * pow(2, t * 1.6) / RATE, 1.0)
		b[i] = (wave(p, .01, SAW) + wave(q, .01, SAW)) * .085 * t * minf(1, (1 - t) * 12) * (.65 + .35 * sin(TAU * t * (6 + 16 * t)))
	o.wind = [to_stream(b)]
	b = buffer(.34); beep(b, 0, 1318.5, .30, TRIANGLE, .11); beep(b, 0, 1975.5, .22, TRIANGLE, .07); beep(b, 0, 2637, .05, SQUARE, .03); o.wound = [to_stream(b)]      # prête
	b = buffer(1.0)                      # le coup chargé : un grave saturé, une longue lame d'air, l'acier qui sonne
	_kick(b, 0, 240, 34, .50, .85); _drive(b, 2.4, .36); breath(b, 0, .05, 8000, 3000, .55, .9); breath(b, .02, .40, 4200, 240, .42, .8); _metal(b, 0, 220, .80, .20); _metal(b, .01, 659, .45, .13)
	o.heavy = [to_stream(_drive(b, 1.2, .66))]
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
	# le colisée : les pattes qui se lèvent, et l'esquive réussie ; la foule est dans mob()
	b = buffer(.8); for i in 4: breath(b, i * .09, .03, 5200, 3200, .26); beep(b, i * .09, 233 + 62 * i, .06, SQUARE, .045)
	beep(b, .36, 98, .40, SAW, .11, 147); o.arm = [to_stream(b)]
	_heavy(o)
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

## Le public du colisée : de petits robots qui sifflent, gazouillent et râlent. Rien sous 420 Hz, le grave est au Gatekeeper.
## Chacun : sa hauteur en hertz, sa part de nasillard, la vitesse de son tremblement.
const DROIDS := [[1500.0, .0, 17.0], [980.0, .18, 11.0], [2050.0, .0, 26.0], [720.0, .50, 8.0], [1250.0, .30, 21.0], [1750.0, .10, 13.0]]
## Leurs syllabes : durée, hauteur au début, à la fin, tremblement, saut d'une trille, râpe.
const CHIRPS := {
	u = [.10, .80, 1.70, .0, .0, .0], d = [.12, 1.60, .75, .0, .0, .0], b = [.05, 1.0, 1.02, .0, .0, .0], w = [.24, 1.05, 1.35, .20, .0, .0],
	t = [.20, 1.10, 1.25, .0, 1.34, .0], r = [.24, .80, .58, .0, .0, 1.0], s = [.60, 1.35, .50, .05, .0, .0], z = [.28, .60, 2.10, .03, .0, .0]}
## Ce qu'ils ont à dire : contents, fâchés, ou pour se moquer d'elle.
const MOBS := {
	yay = ["zbz", "bbbz", "tuz", "ubuz", "wuz", "uuuz"], boo = ["rr", "drs", "rds", "brs", "ddr"],
	tease = ["bub", "wbd", "tdb", "ubdr", "rbu", "bbdt", "udu", "bwu"]}

## Une phrase d'un robot, à 22 kHz, sans écho. long : pour étirer une plainte.
static func droid(who: int, words: String, long := 1.0) -> PackedFloat32Array:
	const SLOW := RATE / 2
	var me: Array = DROIDS[who % DROIDS.size()]; var out := PackedFloat32Array(); var p := 0.0; var gap := int(.012 * SLOW)
	for k in words:
		var q: Array = CHIRPS[k]; var n := int(q[0] * long * randf_range(.8, 1.25) * SLOW); var base: float = me[0] * [.75, .89, 1.0, 1.19, 1.33][randi() % 5]; var o := out.size(); out.resize(o + n + gap)
		var rasp := randf_range(52, 78) / SLOW; var step := 1.0 / SLOW
		for i in n:
			var t := float(i) / n; var f: float = base * q[1] * pow(q[2] / q[1], t if k != "z" else minf(1, t * 1.6) - maxf(0, t - .62) * .35)
			if q[3]: f *= 1 + q[3] * sin(TAU * me[2] * i * step)
			if q[4] and int(i * step * 34) % 2: f *= q[4]
			p = fposmod(p + clampf(f, 420, 4200) * step, 1.0); var turn := TAU * p
			var x: float = sin(turn + .35 * sin(turn)) + me[1] * .5 * sin(turn * 3)
			if q[5]: x *= 1.0 if fposmod(i * rasp, 1.0) < .55 else .12
			out[o + i] = x * minf(1, minf(i / 90.0, (n - i) / 200.0))
	return out

## Le même robot, plus loin, plus haut ou plus bas : k, sa vitesse.
static func _among(out: PackedFloat32Array, one: PackedFloat32Array, at: float, k: float, g: float) -> void:
	var o := int(at * RATE / 2)
	for i in mini(int((one.size() - 2) / k), out.size() - o): var x := i * k; var j := int(x); out[o + i] += lerpf(one[j], one[j + 1], x - j) * g

## La réponse des gradins, trois échos de plus en plus sourds, puis de 22 à 44 kHz.
static func _stands(b: PackedFloat32Array, peak: float) -> AudioStreamWAV:
	var wet := b.duplicate(); wet.resize(b.size() + int(.34 * RATE / 2)); var soft := 0.0
	for i in wet.size():
		var x := 0.0
		for tap: Array in [[1830, .30], [3290, .22], [5150, .14]]: if i >= tap[0] and i - tap[0] < b.size(): x += b[i - tap[0]] * tap[1]
		soft += (x - soft) * .45; wet[i] += soft
	var top := .001
	for x in wet: top = maxf(top, absf(x))
	var o := PackedFloat32Array(); o.resize(wet.size() * 2)
	for i in wet.size(): var x := wet[i] * peak / top * minf(1, (wet.size() - i) / 900.0); o[i * 2] = x; o[i * 2 + 1] = x if i + 1 >= wet.size() else (x + wet[i + 1] * peak / top) / 2
	return to_stream(o)

## Tout ce que le public sait dire, une clameur quand elle prend un coup, une déception quand c'est lui.
static func mob() -> Dictionary:
	var o := {}; var glad: Array[PackedFloat32Array] = []; var sad: Array[PackedFloat32Array] = []
	for k: String in MOBS:
		o[k] = []
		for i in MOBS[k].size():
			var two := [droid(i * 5 + k.length(), MOBS[k][i]), droid(i * 5 + k.length() + 2, MOBS[k][i])]      # une phrase est reprise par tout un rang : une voix seule passe pour celle du Gatekeeper
			var row := PackedFloat32Array(); row.resize(int(1.5 * RATE / 2))
			for v in 7: _among(row, two[v % 2], v * .055 + randf() * .05, randf_range(1, 1.35), randf_range(.45, 1))
			o[k].append(_stands(row, {yay = .26, boo = .24, tease = .20}[k]))
			if k == "yay": glad.append(two[0])
	for i in 5: glad.append(droid(i, "z", 2.2)); sad.append(droid(i, "s", 1.5))
	o.roar = []; o.groan = []
	for n in 4:
		var b := PackedFloat32Array(); b.resize(int(1.7 * RATE / 2))
		for i in 18: _among(b, glad[i % glad.size()], pow(randf(), 1.6) * .8, randf_range(.78, 1.3), randf_range(.35, 1))
		o.roar.append(_stands(b, .42)); b = PackedFloat32Array(); b.resize(int(1.8 * RATE / 2))
		for i in 11: _among(b, sad[i % sad.size()], pow(randf(), 1.6) * .5, randf_range(.72, 1.15), randf_range(.35, 1))
		o.groan.append(_stands(b, .36))
	return o

## Une grosse pièce d'acier qu'on frappe : ses résonances ne sont pas des notes, et les plus aiguës meurent d'abord.
static func _metal(b: PackedFloat32Array, at: float, f: float, d: float, g: float) -> void:
	var o := int(at * RATE)
	for k in 7:
		var step: float = TAU * f * [1.0, 1.47, 2.09, 2.56, 3.39, 4.08, 5.2][k] / RATE; var n := int(d * [1.0, .85, .70, .52, .38, .28, .20][k] * RATE); var a: float = g * [.42, .34, .30, .22, .18, .12, .08][k]
		var fade := pow(.002, 1.0 / n); var turn := k * 1.3
		for i in mini(n, b.size() - o): b[o + i] += a * sin(turn); turn += step; a *= fade

## Du métal qui force : il cède par à-coups, de plus en plus serrés, et chaque à-coup fait sonner la tôle.
static func _creak(b: PackedFloat32Array, at: float, d: float, from: float, to: float, g: float) -> void:
	var o := int(at * RATE); var n := mini(int(d * RATE), b.size() - o); var p := 0.0; var y := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; var hit := 0.0
	for i in n:
		var t := float(i) / n; p += from * pow(to / from, t) / RATE * randf_range(.6, 1.4); hit = 0
		if p >= 1: p -= 1; hit = randf_range(.5, 1) * (.35 + .65 * t)
		var sum := 0.0
		for k in 3:
			var w: float = TAU * [112.0, 263.0, 587.0][k] * (1 + .25 * t) / RATE; const R := .9972
			var now: float = hit + 2 * R * cos(w) * y[k * 2] - R * R * y[k * 2 + 1]
			y[k * 2 + 1] = y[k * 2]; y[k * 2] = now; sum += now * w * 1.6
		b[o + i] += sum * g * minf(1, (1 - t) * 12)

## Saturé, comme une enceinte trop petite pour ce qu'elle joue : c'est ce qui fait entendre le poids sur un petit haut-parleur.
static func _drive(b: PackedFloat32Array, k: float, level: float) -> PackedFloat32Array:
	for i in b.size(): b[i] = tanh(b[i] * k) * level
	return b

## Le poids du Gatekeeper : ses broches cèdent, chacune plus grave ; il force ; il s'arrache ; il retombe sur ses huit pattes.
## Puis sa rafale : onze coups secs, de plus en plus aigus et serrés, et le dernier, où tout son corps suit.
static func _heavy(o: Dictionary) -> void:
	var b: PackedFloat32Array            # le grave sature d'abord ; le métal et l'air viennent par-dessus, sinon il les avale
	for i in 8:
		b = buffer(1.0); var f := 196.0 * pow(.915, i)
		_kick(b, 0, 170 - i * 6, 46 - i, .34, .52); _drive(b, 2.2, .24 + .015 * i)
		breath(b, 0, .022, 2600, 800, .40, .8); _metal(b, .004, f, .85, .30); _metal(b, .055, f * 2.3, .30, .12); o["pin_%d" % (i + 1)] = [to_stream(b)]
	b = buffer(.62); _creak(b, 0, .52, 16, 74, .62); beep(b, 0, 41, .55, SAW, .10, 62); o.strain = [to_stream(_drive(b, 1.3, .50))]
	b = buffer(2.4)                      # l'arrachement
	_kick(b, 0, 210, 27, 1.4, .80); _drive(b, 2.6, .34); breath(b, 0, .07, 5200, 700, .55, .7)
	_metal(b, 0, 87, 2.2, .34); _metal(b, .012, 146, 1.6, .30); _metal(b, .030, 311, .8, .20); _creak(b, .02, .5, 80, 22, .26)
	for i in 9: _metal(b, .22 + .14 * i + randf() * .10, randf_range(300, 900), .20, .12 * (1 - i / 11.0))      # des morceaux de socle retombent
	o.tear = [to_stream(_drive(b, 1.2, .72))]
	b = buffer(1.7)                      # huit pattes, presque ensemble, et le sol qui sonne
	for i in 8: _kick(b, i * .011, 150 - i * 4, 36, .45, .26)
	_kick(b, .02, 96, 25, 1.0, .50); _drive(b, 2.4, .34)
	for i in 8: breath(b, i * .011, .02, 2400, 700, .30, .8); _metal(b, i * .011, 240 + 37 * i, .22, .07)
	_metal(b, .01, 69, 1.6, .34); _metal(b, .02, 118, 1.1, .28); o.land = [to_stream(_drive(b, 1.2, .72))]
	for i in 11:                         # l'air fendu, puis le choc, en un vingtième de seconde
		b = buffer(.20); var up := 1 + i * .055
		_kick(b, .010, 260 * up, 74, .08, .60); _drive(b, 2.2, .17)
		breath(b, 0, .034, 8200, 2400, .62, 1.0); beep(b, 0, 1700 * up, .045, SAW, .12, 240); _metal(b, .010, 390 * up, .15, .24)
		o["jab_%d" % (i + 1)] = [to_stream(_scaled(b, .62 + .02 * i))]
	b = buffer(1.5); _kick(b, .010, 250, 30, .85, .80); _drive(b, 2.6, .32); breath(b, 0, .10, 7600, 900, .62, .7); _metal(b, .010, 123, 1.2, .34); _metal(b, .018, 294, .6, .24)
	for i in 6: _metal(b, .16 + i * .07 + randf() * .05, randf_range(420, 980), .14, .09)
	o.jab_12 = [to_stream(_drive(b, 1.2, .70))]

## Frottement d'une fenêtre qu'on traîne : une seconde de bruit filtré, en boucle.
static func rub() -> AudioStreamWAV:
	var long := buffer(1.1)
	breath(long, 0, 1.1, 700, 700, 1e3, .8)      # le volume est rétabli ci-dessous
	var dg := pow(1e3 / .0008, 1.0 / int(1.1 * RATE))
	var g := 1e-3
	for i in long.size(): long[i] *= g; g *= dg
	var b := long.slice(0, RATE)
	for i in 4410: b[i] = lerpf(long[RATE + i], long[i], i / 4410.0)
	return to_stream(b, true)
