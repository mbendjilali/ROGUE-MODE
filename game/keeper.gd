class_name Keeper
extends RefCounted
## Le Gatekeeper à l'écran : ses pattes, ses volets, son regard. Rien ici ne change le combat : fight.gd décide,
## ceci le montre. Dessiné par shaders/gatekeeper.gdshaderinc.

const LEGS := 8
const REST_Y := [-96.0, -34.0, 32.0, 92.0]      # les pieds au repos, de haut en bas, un côté puis l'autre
const REST_X := [138.0, 168.0, 166.0, 134.0]
const ROOT := [Vector2(74, -62), Vector2(86, -24), Vector2(86, 18), Vector2(74, 54)]
const STRIDE := 42.0                     # au-delà, le pied quitte le sol
const STEP := .13
const WRECK := 2.4                       # détruit, il reste un moment par terre

var foot := PackedVector2Array()
var _from := PackedVector2Array()
var _k := PackedFloat32Array()           # avancement du pas ; 1 : posé
var doors := 0.0
var heat := 0.0
var tilt := 0.0
var look := Vector2.DOWN
var wreck := 0.0
var _at := Vector2.ZERO
var _grown := 0.0
var _stage := 0

func _init() -> void:
	foot.resize(LEGS); _from.resize(LEGS); _k.resize(LEGS); _k.fill(1)

func _rest(i: int) -> Vector2: return Vector2(REST_X[i % 4] * (-1 if i < 4 else 1), REST_Y[i % 4])

func advance(f: Fight.Foe, her: Vector2, dt: float) -> void:
	if f == null:
		if _grown > 0 and wreck <= 0: wreck = WRECK; _grown = 0; _k.fill(1); _from = foot.duplicate()
		if wreck > 0:
			wreck = maxf(.001, wreck - dt); doors = move_toward(doors, .55, dt * 6); heat = 0
			var k := ease(clampf((WRECK - wreck) / .22, 0, 1), .4)
			for i in LEGS: foot[i] = _from[i].lerp(_at + _rest(i) * Vector2(1.22, 1.12) + Vector2(0, 16), k)
		return
	var new := _grown == 0
	var size := f.grown / f.k
	var busy := f.state in [Fight.SWELL, Fight.AIM]
	_grown = f.grown; _stage = f.stage; _at = f.at; wreck = 0
	doors = move_toward(doors, 1.0 if f.frozen() else 0.0, dt * (9 if f.frozen() else 5))
	heat = move_toward(heat, 1.0 if f.state in [Fight.CHARGE, Fight.BLOW] or busy and f.clock < f.warn * .32 else .35 if busy else 0.0, dt * 9)
	look = look.lerp(f.dir if f.state in [Fight.AIM, Fight.CHARGE] else f.at.direction_to(her), 1 - exp(-dt * 8))
	tilt = lerpf(tilt, clampf(f.v.x / 900, -.14, .14) if f.state == Fight.CHARGE else .035 * sin(Time.get_ticks_msec() * .004) if f.frozen() else 0.0, 1 - exp(-dt * 12))
	var reach := .84 if f.state == Fight.SWELL else 1.12 if f.frozen() else .86 if f.state == Fight.CHARGE else clampf(size, .3, 1.5)
	var loose: bool = f.state in [Fight.AWAY, Fight.ARRIVE, Fight.BLOW] or new      # en l'air, ou d'un bond : les pieds suivent le corps
	for i in LEGS:
		var goal := f.at + _rest(i) * reach + (f.v * .10 if f.state != Fight.CHARGE else -f.v * .05)
		if loose: foot[i] = goal if new or f.state == Fight.AWAY else foot[i].lerp(goal, 1 - exp(-dt * 26)); _k[i] = 1; continue
		if _k[i] < 1:
			_k[i] = minf(1, _k[i] + dt / (STEP * (.55 if f.state == Fight.CHARGE else 1.0)))
			foot[i] = _from[i].lerp(goal, _k[i])
		elif foot[i].distance_to(goal) > STRIDE * (1.0 if f.v.length() > 20 else .5) and (_k[_twin(i)] >= 1 or foot[i].distance_to(goal) > STRIDE * 2.2): _k[i] = 0; _from[i] = foot[i]

## Sa voisine : deux pattes côte à côte ne quittent jamais le sol ensemble.
func _twin(i: int) -> int: return i - i % 4 + (i % 4 ^ 1)

func shown() -> bool: return _grown > 0 or wreck > .01

func send(m: ShaderMaterial, f: Fight.Foe, shift: Vector2) -> void:
	if not shown(): m.set_shader_parameter("keep", Vector4.ZERO); return
	var here := minf(1, wreck / 1.1) if f == null else clampf(1 - f.clock / .9, 0, 1) if f.state == Fight.ARRIVE else clampf((f.clock - Fight.AIR + .2) / .2, 0, 1) if f.state == Fight.AWAY else 1.0
	var size := Fight.BOSS if f == null else f.grown
	var k := minf(size / Fight.BOSS, 1.05)
	var c := _at + Vector2(0, 0 if f else 10)
	var leg := PackedVector4Array(); var root := PackedVector2Array()
	for i in LEGS:
		var a: Vector2 = ROOT[i % 4] * Vector2(-1 if i < 4 else 1, 1) * k
		var p := foot[i] - c + Vector2(0, -20 * sin(PI * _k[i]) if _k[i] < 1 else 0.0)
		var knee := (a + p) / 2 + Vector2(signf(a.x) * 14, -34 if f else -8) * k      # vu de dessus, un genou haut remonte vers le haut de l'écran
		root.append(a); leg.append(Vector4(knee.x, knee.y, p.x, p.y))
	for v: Array in [["keep", Vector4(c.x - shift.x, c.y - shift.y, size, here)], ["leg", leg], ["leg_root", root],
		["keep_is", Vector4(doors, heat, _stage if f else 3, 1.0 if f and f.flash > 0 else 0.0)], ["keep_to", Vector4(look.x, look.y, tilt, 1.0 if f == null or f.frozen() else 0.0)]]: m.set_shader_parameter(v[0], v[1])
