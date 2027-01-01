class_name Arrival extends RefCounted
## L'arrivée dans Thread Forest : elle atterrit, on regarde, puis elle parle et le joueur lui répond. Aucune consigne tant qu'il
## se débrouille : marcher s'il ne bouge pas, les lampes si elle y brûle ou s'il sèche. Ici les règles ; world_view.gd les dessine.

signal cue(name: String, under: String, seconds: float)
signal said(line: String)
signal done(answer: String)              # elle a fini de parler ; ce que le joueur lui a répondu, "" s'il s'est tu

const UP := 620.0                        # d'où elle tombe
const HELD := .6                         # le temps que le noir se retire
const LAND := 1.25
const NAMED := 2.4                       # le nom du lieu, puis ses premiers mots
const TALK := 5.8
const SHOWN := 3.4                       # une réplique
const PATIENCE := 12.0                   # elle n'attend pas la réponse plus longtemps
const STILL := 8.0
const STUCK := 30.0

var world: World
var t := 0.0
var line := ""
var line_t := 0.0                        # depuis qu'elle l'a dite
var choices: Array = []
var answer := ""
var _step := 0                           # la question en cours (Texts.ARRIVAL)
var _talking := true
var _landed := false
var _named := false
var _from := Vector2.ZERO
var _still := 0.0
var _stuck := 0.0
var _moved := false
var _dragged := false
var _told := false                       # les lampes sont expliquées

## again : elle est déjà tombée ici. On ne refait que les aides.
func _init(w: World, again := false) -> void:
	world = w; _from = w.at
	if again: _landed = true; _named = true; _talking = false; t = TALK
	w.noise.connect(_heard)

## Brûlée pour la première fois : elle le dit, et les lampes s'expliquent. Une question coupée sera reposée.
func _heard(what: StringName) -> void: if what == &"melt" and not _told: choices = []; _say(Texts.ARRIVAL_BURNT); _lamp()

func height() -> float: return 0.0 if _landed else UP * (1 - clampf((t - HELD) / (LAND - HELD), 0, 1) ** 2)
func busy() -> bool: return _talking or line != ""

func frame(dt: float) -> void:
	t += dt; line_t += dt
	if not _landed:
		world.wait = .2
		if t >= LAND: _landed = true; world.burst = .7; world.noise.emit(&"thud"); world.shake.emit()
		return
	if not _named and t >= NAMED: _named = true; cue.emit(Texts.THREADS, "", 3.0)
	if line and not choices and line_t > SHOWN: line = ""
	if choices and (line_t > PATIENCE or world.awake): choices = []; _step = Texts.ARRIVAL.size(); _say(Texts.ARRIVAL_QUIET)
	if _talking and not line and t >= TALK: _speak()
	if world.at.distance_to(_from) > 40: _moved = true
	_dragged = _dragged or world.dragging
	if not _moved and not busy():
		_still += dt
		if _still > STILL: _moved = true; cue.emit(Texts.INTRO[0], Texts.INTRO[1], 5.0)
	elif _moved and not _dragged and not _told and not world.awake:
		_stuck += dt
		if _stuck > STUCK: _lamp()

func _lamp() -> void: _told = true; cue.emit(Texts.LAMP_TIP[0], Texts.LAMP_TIP[1], 6.0)

func _say(s: String) -> void: line = s; line_t = 0; said.emit(s)

func _speak() -> void:
	if _step < Texts.ARRIVAL.size(): _say(Texts.ARRIVAL[_step][0]); choices = Texts.ARRIVAL[_step][1]
	elif _step == Texts.ARRIVAL.size(): _step += 1; _say(Texts.ARRIVAL_GOAL)
	else: _talking = false; done.emit(answer)

func choose(i: int) -> void:
	if i >= choices.size(): return
	var q: Array = Texts.ARRIVAL[_step]
	said.emit("> " + q[1][i]); answer = q[3][i]; choices = []; _step += 1; _say(q[2][i])

## Où sont ses réponses à l'écran, sous elle. at : sa place à l'écran.
func boxes(at: Vector2, font: Font) -> Array[Rect2]:
	var o: Array[Rect2] = []; var wide := -14.0
	for s: String in choices: wide += font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 36 + 14
	var x := clampf(at.x - wide / 2, 24, 1576 - wide); var y := minf(at.y + 46, 830)
	for s: String in choices:
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 36
		o.append(Rect2(x, y, w, 44)); x += w + 14
	return o
