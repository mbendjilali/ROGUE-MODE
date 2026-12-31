class_name Socket extends World
## Le colisée du Gatekeeper : le socle d'un processeur, derrière la porte de la forêt. Un seul écran, sans fenêtre.
## Le combat commence dès qu'elle entre (Fight.duel). Une fois gagné, elle y marche librement jusqu'à la sortie.

const PIT := Rect2(168, 168, 1264, 610)  # la piste, au fond des gradins
const CENTER := Vector2(800, 473)        # le processeur, et le Gatekeeper endormi dedans
const START := Vector2(330, 473)         # où elle s'arrête en entrant
const LOGE := Vector2(800, 92)           # l'œil y glisse sur un rail
const RAIL := 150.0
const DOORS := 78.0                      # demi-hauteur des deux passages, à gauche et à droite
const BLOCK := [Vector2(0, -136), Vector2(118, 68), Vector2(-118, 68)]      # un radiateur, vu de dessus
const AT := Vector2(-270, 137)           # le premier, depuis le centre ; l'autre est en face, tête en bas

var forest: World                        # d'où elle vient : ses process, ses traces, le temps passé
var blocks: Array[Fight.Block] = []
var fallen: Array[Fight.Block] = []      # ceux qu'il a brisés

func _init(from: World = null) -> void:
	forest = from
	for s: float in [1, -1]:
		var points := PackedVector2Array()
		for p: Vector2 in BLOCK: points.append(CENTER + (AT + p) * s)
		blocks.append(Fight.Block.new(points))
	super("res://socket.json")
	if from: found = from.found; pieces = from.pieces

func trip() -> World: return forest if forest else self
func process() -> float: return forest.process() if forest else 0.0
func trace_count() -> int: return forest.trace_count() if forest else 0
func mood() -> int: return 1
func reset() -> void: if not over: _arrive(START); noise.emit(&"hiss")

## Les gradins arrêtent tout, sauf dans le passage de la sortie.
func _build() -> void:
	super()
	for c in nx * ny: _stone[c] = int(not _open((Vector2(_id(c)) + Vector2(.5, .5)) * CELL)); _star.set_point_solid(_id(c), _stone[c] == 1)

func _open(p: Vector2) -> bool:
	if blocks.any(func(b: Fight.Block) -> bool: return b.reach(p) < BODY): return false
	return PIT.grow(-BODY).has_point(p) or p.x > CENTER.x and absf(p.y - CENTER.y) < DOORS - BODY - 10

## Gagné : la porte est ouverte, elle sort quand elle veut.
func resume(f: Fight, _how: StringName) -> void:
	at = f.at; v = f.v; tail = f.trail.duplicate(); eye = LOGE
	trip().beaten = true
	life = 1; born = 1; wait = 0; busy = false; target = Vector2.INF
	_build()                             # un bloc brisé ne gêne plus

func _touch() -> void: if exit.has_point(at): leave()
