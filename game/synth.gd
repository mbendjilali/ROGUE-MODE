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

## Tous les bruitages du jeu. Chaque nom correspond à un signal noise de game.gd.
static func all() -> Dictionary:
	var o := {}
	var b := buffer(.10); breath(b, 0, .05, 2600, 900, .22); beep(b, 0, 147, .09, SQUARE, .05, 220); o.window = [to_stream(b)]
	b = buffer(.23); breath(b, 0, .03, 5200, 3000, .16); beep(b, 0, 880, .05, SQUARE, .03, 1318); beep(b, 0, 110, .22, TRIANGLE, .12, 165); o.lamp = [to_stream(b)]
	b = buffer(.14); breath(b, 0, .07, 900, 180, .30); beep(b, 0, 110, .13, TRIANGLE, .20, 46); o.drop_window = [to_stream(b)]
	b = buffer(.14); breath(b, 0, .07, 900, 180, .30); beep(b, 0, 165, .13, TRIANGLE, .20, 82); o.drop_lamp = [to_stream(b)]
	b = buffer(.07); breath(b, 0, .04, 1600, 800, .12); beep(b, 0, 220, .06, SQUARE, .025, 165); o.undo = [to_stream(b)]
	b = buffer(.20); beep(b, 0, 98, .07, SQUARE, .05); beep(b, .09, 92, .10, SQUARE, .05); o.locked = [to_stream(b)]
	b = buffer(.18); beep(b, .07, 392, .10, SQUARE, .028, 147); o.freeze = [to_stream(b)]
	b = buffer(.23); beep(b, 0, 1318, .06, SQUARE, .03); beep(b, .16, 1318, .06, SQUARE, .03); o.alert = [to_stream(b)]
	b = buffer(2.4); breath(b, 0, 2.4, 300, 3400, .11, 3); o.sweep = [to_stream(b)]
	b = buffer(.26); beep(b, 0, 130, .25, SQUARE, .05, 70); o.empty = [to_stream(b)]
	b = buffer(.51); beep(b, 0, 190, .5, SAW, .05, 80); o.burn = [to_stream(b)]
	b = buffer(.41); beep(b, 0, 120, .4, SAW, .05, 50); o.melt = [to_stream(b)]
	b = buffer(.19); beep(b, 0, 420, .18, SQUARE, .03, 840); o.open = [to_stream(b)]
	b = buffer(.19); beep(b, 0, 240, .18, SQUARE, .03, 90); o.close = [to_stream(b)]
	o.step = []
	for n: float in [110, 130.8, 146.8, 164.8, 196, 220]:
		b = buffer(.07); beep(b, 0, n, .06, TRIANGLE, .13, n * .72); breath(b, 0, .035, 1500 + randf() * 1200, 600, .06, 2); o.step.append(to_stream(b))
	b = buffer(.5)                       # allumage du tube
	for i in b.size(): b[i] = (randf() * 2 - 1) * pow(1 - float(i) / b.size(), 2) * .06
	beep(b, 0, 60, .12, SQUARE, .05, 38); o.hiss = [to_stream(b)]
	b = buffer(1.05)                     # fin de niveau : la faille aspire tout, puis trois notes en la mineur
	breath(b, 0, .38, 3400, 140, .34, 1.2); beep(b, 0, 110, .55, TRIANGLE, .24, 30)
	chip_note(b, .22, 659.3, .10); chip_note(b, .34, 523.3, .10); chip_note(b, .46, 440, .55, true); o.swallow = [to_stream(b)]
	_fight(o)
	return o

static func _fight(o: Dictionary) -> void:
	var b := buffer(.13); breath(b, 0, .12, 3800, 900, .30); o.slash = [to_stream(b)]
	b = buffer(.22); breath(b, 0, .2, 3000, 260, .45); beep(b, 0, 130, .18, TRIANGLE, .12, 55); o.slash_heavy = [to_stream(b)]
	b = buffer(.12); breath(b, 0, .05, 2400, 700, .35); beep(b, 0, 220, .10, SQUARE, .07, 70); o.hit = [to_stream(b)]
	b = buffer(.42); breath(b, 0, .3, 2600, 110, .40); beep(b, 0, 330, .4, SAW, .08, 38); o.kill = [to_stream(b)]
	b = buffer(.25); breath(b, 0, .04, 5200, 3000, .3); beep(b, 0, 1174, .2, SQUARE, .035); beep(b, 0, 1760, .24, TRIANGLE, .08); o.parry = [to_stream(b)]
	b = buffer(.6); breath(b, 0, .05, 6000, 3000, .4); beep(b, 0, 1318, .2, SQUARE, .04); beep(b, .06, 1760, .25, SQUARE, .04); beep(b, .12, 2637, .45, TRIANGLE, .10); o.parry_perfect = [to_stream(b)]
	b = buffer(.17); breath(b, 0, .16, 600, 2800, .26); o.dash = [to_stream(b)]
	b = buffer(.56); beep(b, 0, 196, .18, SQUARE, .035, 294); beep(b, .19, 294, .18, SQUARE, .035, 440); beep(b, .38, 440, .17, SQUARE, .04, 660); o.warn = [to_stream(b)]
	b = buffer(.46); breath(b, 0, .45, 420, 2400, .38); beep(b, 0, 70, .4, TRIANGLE, .18, 130); o.charge = [to_stream(b)]
	b = buffer(.36); breath(b, 0, .28, 2000, 90, .60); beep(b, 0, 95, .34, TRIANGLE, .32, 34); o.crash = [to_stream(b)]
	b = buffer(.14); beep(b, 0, 95, .13, TRIANGLE, .24, 45); o.thud = [to_stream(b)]
	b = buffer(.09); breath(b, 0, .08, 4600, 2600, .13, 2); o.scorch = [to_stream(b)]
	b = buffer(.34); breath(b, 0, .12, 1500, 200, .4); beep(b, 0, 175, .32, SAW, .09, 42); o.hurt = [to_stream(b)]
	b = buffer(.75); chip_note(b, 0, 440, .1); chip_note(b, .12, 523.3, .1); chip_note(b, .24, 659.3, .45, true); o.wave = [to_stream(b)]

	b = buffer(.7); breath(b, 0, .1, 5200, 1800, .5); breath(b, .06, .5, 2600, 300, .3); beep(b, 0, 520, .5, SAW, .07, 48); beep(b, .05, 1480, .12, SQUARE, .03, 620); o.shield_break = [to_stream(b)]
	b = buffer(.3); beep(b, 0, 587, .1, TRIANGLE, .10); beep(b, .09, 880, .2, TRIANGLE, .10); o.shield_back = [to_stream(b)]
	b = buffer(.5); for i in 4: beep(b, i * .07, [440, 554.4, 659.3, 880][i], .16, SQUARE, .035); o.ready = [to_stream(b)]
	b = buffer(.45); breath(b, 0, .24, 500, 5200, .4); beep(b, 0, 110, .24, SAW, .07, 880); beep(b, .22, 1760, .2, SQUARE, .035); o.super = [to_stream(b)]
	b = buffer(.16); breath(b, 0, .07, 5200, 1100, .45); beep(b, 0, 330, .14, SQUARE, .07, 82); o.super_hit = [to_stream(b)]
	b = buffer(1.3); breath(b, 0, 1.2, 160, 420, .5, 2); beep(b, 0, 55, 1.2, SAW, .16, 41); beep(b, 0, 58.3, 1.2, SAW, .16, 43); o.big = [to_stream(b)]
	b = buffer(.7); beep(b, 0, 98, .3, SAW, .11, 104); beep(b, .32, 98, .34, SAW, .13, 139); beep(b, .32, 208, .3, SQUARE, .03, 294); o.big_warn = [to_stream(b)]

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

static func hum() -> AudioStreamWAV:     # la lampe qu'on déplace : un triangle à 110 Hz, onze périodes exactes
	var b := PackedFloat32Array()
	b.resize(4410)
	for i in 4410: b[i] = wave(fposmod(i * 110.0 / RATE, 1.0), 0, TRIANGLE)
	return to_stream(b, true)
