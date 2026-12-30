class_name Fight extends RefCounted
## Le combat contre les Sentinelles. Aucun affichage ici : arena.gd dessine, main.gd transmet les commandes.
## Trois terrains : l'arène de la touche DEBUG, un lieu de la forêt quand MIA atteint une faille gardée (ambush),
## et la grande carte quand l'œil de ROGUE la voit (hunt) : là, on peut aussi s'en sortir en se cachant.
##
## Le dilemme : un seul bouclier pour deux menaces. Tourné vers la lampe il fait de l'ombre, tourné vers la Sentinelle
## il arrête sa charge. Les Sentinelles se placent exprès à l'opposé de la lampe.

signal noise(sound: StringName)
signal cue(name: String, under: String, seconds: float)      # bandeau
signal spoken(text: String)
signal spark(at: Vector2, dir: Vector2, kind: int, count: int)      # kind : 0 encre, 1 métal, 2 éclat de fenêtre, 3 impact d'épée

# ---------- réglages : tout ce qui change la sensation est ici ----------
const FIELD := Rect2(0, 36, 1600, 864)
const INK := 100.0                       # sa vie
const LIGHT_DRAIN := 21.0                # encre perdue par seconde en pleine lumière
const SHADE_GAIN := 2.5                  # encre rendue par seconde dans l'ombre
const SHADE_WAIT := .8                   # après ce temps sans lumière
const HIT_COST := 25.0
const KILL_GAIN := 5.0
const WAVE_GAIN := 20.0                  # encre rendue entre deux vagues
const SPEED := 340.0
const GUARD_SPEED := 175.0
# ruée (espace) : elle file là où pointe l'épée, traverse les Sentinelles et les blesse ; rien ne la touche pendant ce temps
const RUSH_SPEED := 1300.0
const RUSH_TIME := .19
const RUSH_REST := .55
const RUSH_HIT := 1
# frappe tournoyante (espace et clic) : tout ce qui l'entoure est touché, assommé, et les fenêtres volent
const SMASH_TIME := .18
const SMASH_REACH := 165.0
const SMASH_HIT := 2
const SMASH_REST := 2.4                  # la ruée suivante se fait attendre : c'est le prix
const TOGETHER := .12                    # espace et clic comptent ensemble à ce temps près, dans un ordre ou dans l'autre
const REACH := 88.0                      # épée
const ARC := 1.15                        # demi-angle, en radians
const SWING := .15
const SWING_REST := .27
const SHIELD := Vector2(10, 46)          # demi-épaisseur, demi-largeur
const SHIELD_AT := 40.0
const PANE_T := .7                       # hauteurs, donc longueurs d'ombre, comme dans les puzzles (.3 à .6)
const FOE_T := .8
const SHIELD_T := 2.0
const SHIELD_HP := 100.0
const SHIELD_BURN := 16.0                # solidité perdue par seconde face à la lampe
const SHIELD_HIT := 30.0                 # par charge arrêtée ; une parade parfaite ne l'use pas
const SHIELD_BACK := 3.0                 # secondes pour se refaire entièrement, une fois baissé
const SHIELD_BROKEN := 5.0               # secondes sans bouclier s'il est brisé
const GUARD_ANGLE := 1.0
const PERFECT := .2                      # bouclier levé depuis moins longtemps que ça : parade parfaite
const BODY := 17.0
const FOE := 29.0                        # rayon des chocs
const FOE_BOX := Vector2(34, 31)         # demi-taille de sa fenêtre, celle qui fait de l'ombre
const FOE_HP := 5
const FOE_SPEED := 255.0
const FOE_TURN := 9.0                    # vivacité : plus grand, elle change plus vite de direction
const WARN := .48                        # annonce de la charge
const WARN_AGAIN := .30                  # annonce des charges qui s'enchaînent
const LOCK := .17                        # fin de l'annonce : la direction ne change plus
const CHARGE_SPEED := 1020.0
const CHARGE_LENGTH := 520.0
const RECOVER := .5
const LEAD := .20                        # elle vise où MIA sera dans ce temps-là
const STUN := .8                         # assommée : fenêtre lancée par MIA
const STUN_PARRY := 1.15                 # par une parade parfaite
const STAGGER := .4                      # simplement repoussée : bouclier, mur, ou fenêtre percutée toute seule
const HOLD := .06                        # frappée, elle seule se fige un instant : le jeu, lui, ne s'arrête jamais
const HOLD_HEAVY := .10
const RECOIL := 250.0                    # et l'épée repousse un peu MIA
# la lampe ennemie : on ne se cache pas derrière elle
const AURA := 170.0                      # elle brûle tout autour d'elle, faisceau ou pas
const ORBIT := .15                       # radians par seconde autour de l'arène
const BLIND := 560.0                     # MIA hors du faisceau et plus près que ça…
const BLIND_FOR := 1.0                   # …pendant ce temps : la lampe saute à l'opposé
const LEAP := .5                         # noir pendant le saut
const POISE := 3.0                       # après un étourdissement, elle résiste au suivant pendant ce temps
const SNAP_NEAR := 118.0                 # MIA reste collée à elle : morsure
const SNAP_AFTER := .32
const SNAP_WARN := .38
const SNAP_LENGTH := 230.0
const SNAP_HIT := 12.0
const SLIP := .16                        # pas de côté quand l'épée part
const SLIP_SPEED := 780.0
const SLIP_REST := 1.7
const SLIP_CHANCE := .5
const PLACES := [0.0, .9, -.9, 1.8, -1.8, 2.6]      # angles d'où elles encerclent MIA ; 0 : à l'opposé de la lampe
const STEP := 40.0                       # maille du plan qui leur sert à contourner les obstacles
const FED_UP := 5.0                      # après ce temps sans pouvoir approcher, elle charge d'où elle est
const PANE_DRAG := 3.0
const PANE_HP := 4.5                     # une charge en retire 1, celle du super-sbire 1,5
const LOCKED := [1, 3]                   # fenêtres verrouillées : Task manager et Terminal
const PANE_SIZE := [Vector2(310, 206), Vector2(320, 150), Vector2(270, 180), Vector2(260, 182)]
# super-sbire : sa charge traverse les fenêtres ordinaires et plie le bouclier. Un mur, une fenêtre verrouillée
# ou une parade parfaite l'arrêtent.
const BIG := 1.75                        # taille, par rapport à une Sentinelle
const BIG_HP := 14
const BIG_SPEED := 170.0
const BIG_WARN := .7
const BIG_WARN_AGAIN := .5
const BIG_CHARGE := 900.0
const BIG_LENGTH := 640.0
const BIG_CHAIN := 2                     # charges qui suivent la première
const BIG_REST := 1.0
const BIG_RAGE := .5                     # sous cette part de sa vie, il s'emporte : annonces plus courtes
const BIG_HIT := 32.0
const BIG_SHIELD_HIT := 55.0
# super-combo : « select all, delete »
const FURY := 100.0                      # barre pleine
const FURY_HIT := 3.0
const FURY_KILL := 4.0
const FURY_PARRY := 8.0
const FURY_WAIT := 5.0                   # la barre redescend après ce temps sans toucher
const FURY_FALL := 5.0
const SUPER_BOX := Vector2(350, 250)     # demi-taille de la sélection
const SUPER_DRAW := .22                  # le temps de tracer la sélection
const SUPER_BEAT := .09
const SUPER_HITS := 6
## Par vague : sentinelles en tout, en même temps, charges simultanées, charges enchaînées,
## vitesse de rotation du faisceau, demi-angle du faisceau (en radians), super-sbires (compris dans le total).
const WAVES := [[2, 2, 1, 1, .42, 1.0, 0], [3, 2, 2, 1, .48, 1.05, 0], [5, 3, 2, 1, .54, 1.1, 0], [5, 3, 2, 2, .60, 1.15, 1],
	[7, 3, 2, 2, .64, 1.2, 0], [7, 4, 2, 2, .68, 1.25, 1], [9, 4, 3, 2, .74, 1.3, 2]]
const EXIT := Rect2(1520, 400, 80, 130)  # la faille qui s'ouvre après la dernière vague
const DESK := [[Vector2(430, 196), PANE_SIZE[0], 0, false], [Vector2(930, 300), PANE_SIZE[1], 1, true],
	[Vector2(950, 600), PANE_SIZE[2], 2, false], [Vector2(400, 482), PANE_SIZE[3], 3, true]]
# une faille gardée : un combat court, dans le décor du puzzle ; le super-sbire arrive en dernier et porte l'objet
const GUARDS := [[2, 2, 1, 1, .40, .95, 0], [3, 2, 2, 1, .46, 1.0, 0], [4, 3, 2, 2, .54, 1.05, 1]]
const KINDS := ["notes", "alert", "image", "term", "clock", "anti"]      # sorte d'une fenêtre, dans l'ordre de windows.gd
const TRAP := 3.0                        # la faille se referme, la lampe s'éteint…
const TRAP_LIGHT := 1.3                  # …et se rallume, rouge, ce temps avant la fin
const TRUNK := -8.0                      # on entre un peu sous le feuillage, pas dans le tronc
const TAKE := 2.2                        # elle brandit l'objet
# une poursuite sur la grande carte : une vague de plus en plus fournie, puis le calme
const HUNTS := [[[2, 2, 1, 1, .42, .75, 0]], [[3, 2, 2, 1, .46, .80, 0]], [[4, 3, 2, 1, .50, .85, 0]], [[4, 3, 2, 2, .54, .90, 0]]]
# la sortie : un mini-boss, le Gatekeeper, qui porte les trois cadenas de la porte. L'œil éclaire, comme toujours ;
# il ne se bat pas (décision de Moussa : seulement à l'affrontement final). Un cadenas brisé : il appelle des renforts.
const GATE := [[0, 3, 2, 1, .46, .85, 0]]
const BOSS := 2.9                        # taille
const BOSS_HP := 180
const BOSS_LOCKS := 3
const BOSS_GAIN := 25.0                  # vie rendue quand un cadenas saute
const BOSS_POISE := 6.0                  # assommé une fois, il ne l'est plus avant ce temps
const BOSS_GIRTH := 48.0                 # devant un arbre ou une clôture : plus fin que sa fenêtre
const BOSS_SPEED := 150.0
const BOSS_CALL := 2                     # Sentinelles appelées à chaque cadenas brisé
const BOSS_REST := 1.3                   # après une attaque ratée ou bloquée, il ne répond plus : c'est le moment de frapper
const BOSS_AGAIN := .5                   # si elle a porté, il repart aussitôt
const BOSS_FROZEN := 3                   # les coups comptent alors triple
# « maximize » : il s'agrandit d'un coup. Un cadre montre jusqu'où
const MAX_NEAR := 290.0
const MAX_SIZE := 6.9
const MAX_WARN := 1.0
const MAX_TIME := .16
const MAX_HIT := 28.0
const MAX_SHIELD := 70.0                 # le bouclier l'arrête, mais y laisse beaucoup
# « minimize » : il disparaît, son cadre la suit, puis il retombe dessus
const AIR := 1.15
const AIR_LOCK := .5                     # le cadre ne bouge plus : en courant tout droit, on en sort de justesse
const LAND_SIZE := 4.2
const ORBITS := [Vector2(715, 350), Vector2(640, 315)]      # le tour de la lampe : arène, grande carte (la caméra bouge un peu)
const GATE_TRAP := 3.4                   # à la sortie, le temps de tout voir arriver avant de se battre
const HUNT_REACH := 1250.0               # l'œil éclaire plus loin qu'en patrouille, mais jamais toute la carte
const SIGHT := 440.0                     # une Sentinelle la voit de là, si rien n'est entre elles
const SIGHT_UNDER := 130.0               # …ou de là, quand elle est sous une fenêtre
const HUNT_DRAIN := 15.0                 # l'œil y brûle moins que dans l'arène : l'ombre est plus loin
const LOSE := 3.2                        # ni l'œil ni une Sentinelle ne la voit pendant ce temps : ils abandonnent
const UNSEEN := .25                      # au-delà, elles la cherchent là où elles l'ont vue

enum { ARRIVE, STALK, AIM, CHARGE, REST, STUNNED, SWELL, BLOW, AWAY }      # les trois derniers : le mini-boss seulement

class Pane:                              # fenêtre : un abri qu'on peut pousser
	var box: Rect2
	var slot := 0                        # emplacement dans l'atlas
	var place := 0                       # sa ligne dans layout
	var v := Vector2.ZERO
	var hp := PANE_HP
	var kind := 0
	var fixed := false                   # verrouillée : ni l'épée ni les charges ne la bougent
	var thrown := false                  # lancée à l'épée : elle blesse
	var struck := []
	var shown := 0.0

class Foe:
	var at: Vector2
	var v := Vector2.ZERO
	var hp := FOE_HP
	var big := false
	var boss := false                    # le Gatekeeper ; il est aussi « big »
	var grown := 1.0                     # taille à l'écran, et celle de son ombre
	var stage := 0                       # cadenas brisés
	var spot := Vector2.ZERO             # là où il va retomber
	var last := STALK                    # sa dernière attaque
	var hits := false                    # ce coup a déjà touché
	var small := 1.0                     # « maximize » : taille au départ, et à l'arrivée
	var wide := 1.0
	func there() -> bool: return state != ARRIVE and state != AWAY
	func frozen() -> bool: return boss and state in [REST, STUNNED] and not landed      # « Not Responding » : l'épée lui fait plus mal
	var landed := false                  # …sauf si sa dernière attaque l'a blessée
	var k := 1.0                         # taille
	var state := ARRIVE
	var clock := .9
	var warn := WARN                     # durée de l'annonce en cours
	var dir := Vector2.RIGHT
	var left := 0.0                      # longueur de charge restante
	var patience := 0.0
	var place := 0
	var chain := 0                       # charges à enchaîner encore
	var flash := 0.0
	var hold := 0.0                      # figée par un coup
	var swing_seen := -1
	var rush_seen := -1
	var smash_seen := -1
	var poise := 0.0
	var near_for := 0.0                  # depuis combien de temps MIA est tout contre elle
	var snap := false                    # charge courte
	var carry := ""                      # la trace qu'elle porte
	var slip := 0.0
	var slip_rest := 0.0
	var raging := false
	var round := false                   # un obstacle la sépare de sa place : elle le contourne
	var look_in := 0.0                   # temps avant de regarder à nouveau

# terrain
var field := FIELD                       # là où l'on peut aller
var middle := FIELD.get_center()         # l'œil tourne autour de ce point ; en poursuite, il suit MODE 4
var hunting := false
var sealed := false                      # pas de fuite possible
var drain := LIGHT_DRAIN
var light_reach := INF                         # portée de la lumière
var ducts: Array[PackedFloat64Array] = []      # faisceaux de câbles : on ne les traverse pas, mais on voit par-dessus
var known := Vector2.ZERO                # là où ils l'ont vue pour la dernière fois
var joined: Array[World.Patrol] = []     # les patrouilles qui étaient là
var dropped := Vector2.ZERO              # où est tombée celle qui portait une trace
var full := INK                          # sa vie entière : les traces l'augmentent
var orbit: Vector2 = ORBITS[0]
var lost := 0.0                          # depuis combien de temps ils ne la voient plus
var outcome := &""                       # fin d'une poursuite : won, hid ou fell
var _world: World
var _near_t := 0.0
var _plan_area := FIELD
var waves: Array = WAVES
var layout: Array = DESK                 # fenêtres au début d'une vague : coin, taille, sorte, verrouillée
var exit := EXIT
var home := Vector2(250, 520)            # où elle reprend une vague
var props: Array[Logic.Win] = []         # arbres, rochers, champignons : ils font de l'ombre
var solid: Array[Logic.Win] = []         # les deux premiers arrêtent aussi tout le monde
var prize := ""                          # l'objet que ces Sentinelles gardent ; vide dans l'arène
var prize_at := Vector2.INF              # tombé ici, une fois la dernière battue
var taken := 0.0                         # elle vient de le prendre : temps restant
var trap := 0.0                          # début d'une embuscade : temps restant avant de la diriger
var dusk := 0.0                          # 1 : la lampe s'est rendormie, le combat est fini
var _plan := PackedInt32Array()          # distance à MIA, maille par maille
var _plan_at := -9.0
var _last_fall := Vector2(800, 450)

var panes: Array[Pane] = []
var foes: Array[Foe] = []
var wave := 0
var to_come := 0
var pause := 0.0
var time := 0.0
var restarts := 0
var parries := 0
var won := false
var opened := 0.0                        # ouverture de la faille de sortie
var gone := 0.0                          # aspirée par la sortie
var note := ""                           # dernière ligne du journal
var boom := 0.0                          # l'explosion du super-combo vient d'avoir lieu
var hit_id := 0                          # dernier coup d'épée qui a touché
var blind := 0.0                         # depuis quand la lampe ne la rattrape plus
var burst := 0.0

# commandes
var steer := Vector2.ZERO
var aim_at := Vector2(1200, 450)
var guard := false

# MIA
var at := Vector2(260, 470)
var v := Vector2.ZERO
var aim := Vector2.RIGHT
var ink := INK
var light := 0.0                         # part de son corps éclairée, 0 à 1
var shade_for := 0.0
var dead := 0.0
var safe_for := 0.0                      # invulnérable après un coup
var rushing := 0.0                       # ruée en cours : temps restant
var rush_rest := 0.0
var rush_dir := Vector2.RIGHT
var rush_from := Vector2.ZERO
var rush_id := 0
var smash := 0.0                         # frappe tournoyante en cours
var smash_id := 0
var _since_rush := 9.0
var spent := true                       # une seule frappe tournoyante par ruée
var swing := 0.0
var swing_rest := 0.0
var swing_id := 0
var swing_side := 1.0
var combo := 0
var _combo_t := 0.0
var _slash_wish := 0.0
var _rush_wish := 0.0
var guarding := false
var guard_for := 0.0
var shield := SHIELD_HP
var broken := 0.0                        # temps restant sans bouclier
var fury := 0.0                          # barre de combo
var rampage := 0.0                       # super-combo en cours : temps restant
var marked: Array[Foe] = []              # sélectionnées
var super_at := Vector2.ZERO
var beats := 0                           # coups déjà portés
var _fury_wait := 0.0
var _super_wish := 0.0
var _scorch := 0.0
var trail: Array[Vector2] = []

# lampe
var lamp := Vector2(1380, 180)
var lamp_a := -.6
var beam := PI
var cone := 1.0
var shades: Array[PackedVector3Array] = []           # une ombre par obstacle : six demi-plans
var lamp_off := 0.0
var _lamp_from := Vector2.ZERO           # dans la forêt, elle quitte sa place pour se mettre à tourner
var _lamp_in := 1.0
var _seen := 0.0
var _place := 0
var _reopen := 0.0

func start() -> void:
	time = 0; restarts = 0; parries = 0; won = false; wave = 0; fury = 0; cone = waves[0][5]
	_begin_wave()

## MIA a atteint une faille gardée. Le puzzle devient l'arène : mêmes arbres, fenêtres là où le joueur les a laissées.
func ambush(s: Logic.Situation, door: Logic.Door, from: Vector2) -> void:
	waves = GUARDS; prize = door.guard; exit = door.box; props = s.props
	solid = s.props.filter(func(o: Logic.Win) -> bool: return not o.light)
	layout = s.wins.map(func(b: Logic.Win) -> Array: return [Vector2(b.x, b.y), Vector2(b.w, b.h), KINDS.find(b.kind), b.fixed])
	home = _free_spot(from)
	start()
	at = from; trail.fill(from); trap = TRAP; safe_for = 0
	_lamp_from = Vector2(s.lamp_x, s.lamp_y); lamp = _lamp_from; _lamp_in = 0
	lamp_a = ((lamp - FIELD.get_center()) / orbit).angle()
	lamp_off = TRAP - TRAP_LIGHT; beam = (home - lamp).angle()
	note = Texts.HELP_ME; burst = 1
	noise.emit(&"trap"); spoken.emit(Texts.TRAPPED)

## L'œil l'a vue. Le combat commence là où elle est, avec les fenêtres là où elles sont, et la suit partout.
func hunt(w: World, plan: Array, closed := false) -> void:
	waves = plan; hunting = true; sealed = closed; _world = w; light_reach = World.EYE_REACH; drain = HUNT_DRAIN
	field = Rect2(Vector2.ZERO, w.size); at = w.at; home = w.at; middle = _framed(w.at); known = w.at; orbit = ORBITS[1]
	full = INK + w.process()
	layout = []
	for i in w.wins.size():
		var b := w.wins[i]
		if w.zone_of[i] == 0: layout.append([Vector2(b.x, b.y), Vector2(b.w, b.h), 0, false, i])
	_gather()
	start()
	cone = World.EYE_CONE; at = w.at; v = w.v; trail = w.tail.duplicate(); safe_for = .9; pause = .35
	_seen = 1.6
	if closed or w.eye.distance_to(middle) < 1050:      # il est là : il ouvre l'œil, puis se met à tourner
		lamp = w.eye if w.eye.distance_to(middle) < 1050 else World.POST; _lamp_from = lamp; _lamp_in = 0
		lamp_a = ((lamp - middle) / orbit).angle()
	else:                                # il est loin : il surgit en face d'elle, bien en vue
		lamp_a = ((at - middle) / orbit).angle() + PI if at.distance_to(middle) > 60 else -2.8
		lamp = middle + Vector2.from_angle(lamp_a) * orbit; lamp_off = .7; noise.emit(&"leap")
		spark.emit.call_deferred(lamp, Vector2.ZERO, 2, 18)
	beam = (at - lamp).angle()
	for q in w.patrols:                  # celles qui étaient là entrent dans le combat, là où elles sont
		if closed or joined.size() >= waves[0][1] or q != w.caller and not (w.looking(q) and q.at.distance_to(at) < 620): continue
		joined.append(q); to_come -= 1
		var f := Foe.new()
		f.at = _clear(q.at, FOE + 2); f.dir = Vector2.from_angle(q.dir); f.state = STALK; f.clock = .45; f.carry = q.carry
		_place += 1; f.place = _place % PLACES.size(); foes.append(f)
	dropped = at
	if not closed: return
	trap = GATE_TRAP; lamp_off = GATE_TRAP - TRAP_LIGHT; safe_for = 0; burst = 1      # la sortie se referme et la repousse ; on voit tout arriver
	home = _clear(Vector2(w.exit.position.x - 320, w.exit.get_center().y + 190), BODY + 4)
	noise.emit(&"trap")

## Le milieu de ce que montre la caméra quand elle suit p : au bord de la carte, l'écran s'arrête.
func _framed(p: Vector2) -> Vector2: return p.clamp(field.position + Vector2(800, 468), field.end - Vector2(800, 432))

## Ce qui l'entoure : inutile d'examiner toute la carte à chaque pas.
func _gather() -> void:
	_near_t = .4
	props = _world.props.filter(func(o: Logic.Win) -> bool: return at.distance_to(Vector2(o.x + o.w / 2, o.y + o.h / 2)) < 1500)
	solid = props
	ducts.assign((_world.walls + _world.mouths).filter(func(a: PackedFloat64Array) -> bool: return World._to_line(at, a) < 1300))

## La voient-ils encore ? Assez longtemps hors de vue, ils abandonnent.
func _watch(dt: float) -> void:
	_near_t -= dt
	if _near_t <= 0: _gather()
	var far := SIGHT_UNDER if covered() else SIGHT
	if sealed or light > 0 or rampage > 0 or foes.any(func(f: Foe) -> bool: return f.there() and f.at.distance_to(at) < far * (1.15 if f.big else 1.0) and _sight(f.at, at)):
		known = at; lost = maxf(0, lost - dt * 4)
		return
	lost += dt
	if lost < LOSE or sealed: return
	won = true; outcome = &"hid"
	for f in foes: spark.emit(f.at, Vector2.ZERO, 2, 14)
	foes.clear(); to_come = 0; lamp_off = 1e9
	noise.emit(&"lose"); spoken.emit(Texts.HID[0])

func _sight(a: Vector2, b: Vector2) -> bool:
	for o in solid: if Geometry2D.segment_intersects_circle(a, b, Vector2(o.x + o.w / 2, o.y + o.h / 2), o.w / 2 - 6) >= 0: return false
	for w in panes:
		if w.box.has_point(b) or w.box.has_point(a): continue
		if Geometry2D.intersect_polyline_with_polygon([a, b], [w.box.position, Vector2(w.box.end.x, w.box.position.y), w.box.end, Vector2(w.box.position.x, w.box.end.y)]): return false
	return true

## Le calme revient : l'œil se ferme, elle peut déjà bouger, puis l'exploration reprend.
func _settle(dt: float) -> void:
	dusk = minf(1, dusk + dt / 1.1)
	guard = false; light = 0; swing = 0; smash = 0; _rush_wish = 0; lamp_off = 1e9; lost = 0
	_move_mia(dt); _drag_trail(dt)

func finished() -> bool: return hunting and outcome != &"" and (outcome == &"fell" or dusk >= 1)

## Tout près de p, à découvert et sans arbre.
func _free_spot(p: Vector2) -> Vector2:
	for r: float in [110, 150, 190, 230, 270]:
		for i in 24:
			var q := p + Vector2.from_angle(i * TAU / 24) * r
			if field.grow(-60).has_point(q) and _clear(q, 40) == q and not layout.any(func(l: Array) -> bool: return Rect2(l[0], l[1]).grow(30).has_point(q)): return q
	return p

## Le même point, repoussé hors des troncs et des rochers.
func _clear(p: Vector2, r: float) -> Vector2:
	for o in solid:
		var c := Vector2(o.x + o.w / 2, o.y + o.h / 2)
		var edge := o.w / 2 + TRUNK + r
		if p.distance_to(c) < edge: p = c + (c.direction_to(p) if p != c else Vector2.RIGHT) * edge
	for a in ducts:
		var c := Geometry2D.get_closest_point_to_segment(p, Vector2(a[0], a[1]), Vector2(a[2], a[3]))
		if p.distance_to(c) < a[4] + r: p = c + (c.direction_to(p) if p != c else Vector2(a[3] - a[1], a[0] - a[2]).normalized()) * (a[4] + r)
	return p

func restart_wave() -> void:
	if trap > 0 or prize_at != Vector2.INF: return
	if hunting: outcome = &"fell"
	elif won: start()
	else:
		restarts += 1; _begin_wave()
		note = Texts.MELTED[0]

func _begin_wave() -> void:
	foes.clear(); panes.clear()
	for i in layout.size(): _open(layout[i][0], layout[i][2], layout[i][1], layout[i][3], i)
	for p in panes: p.shown = 1; if hunting: p.slot = layout[p.place][4]
	opened = 0; gone = 0
	at = home; v = Vector2.ZERO; ink = full; dead = 0; safe_for = 1; rushing = 0; smash = 0; rush_rest = 0; swing = 0; guard_for = 0
	shield = SHIELD_HP; broken = 0; rampage = 0; marked.clear()
	trail.clear()
	for i in 7: trail.append(at)
	lamp_off = 0; _seen = 0; boom = 0; blind = 0
	to_come = waves[wave][0]; pause = 1.4
	burst = .8
	noise.emit(&"alarm" if hunting else &"hiss"); _announce()

func _announce() -> void:
	if hunting: return
	note = Texts.GUARD_NOTES[wave] if prize else Texts.WAVE_NOTES[wave]
	spoken.emit(Texts.wave(wave, waves.size()))

func _open(corner: Vector2, kind: int, size: Vector2 = PANE_SIZE[kind], fixed := kind in LOCKED, place := -1) -> void:
	var w := Pane.new()
	w.box = Rect2(corner, size); w.kind = kind; w.fixed = fixed; w.place = place
	while panes.any(func(o: Pane) -> bool: return o.slot == w.slot): w.slot += 1
	panes.append(w)

# ---------- commandes instantanées, gardées un court instant pour ne jamais « avaler » un clic ----------

func slash() -> void: _slash_wish = .16
func rush() -> void: _rush_wish = .14
func unleash() -> void: _super_wish = .3

# ---------- lumière ----------

## L'ombre d'un quadrilatère de hauteur t, la même que dans les puzzles : tout ce qui est entre lui et son agrandissement 1 + t
## vu de la lampe. Le point p est à l'ombre si, pour les six plans, x * p.x + y * p.y + z <= 0.
## Le shader dessine ces mêmes plans : l'image et la règle ne peuvent pas diverger.
static func shadow_of(l: Vector2, q: PackedVector2Array, t: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var center := (q[0] + q[2]) / 2
	var front := []
	for i in 4:                          # les côtés face à la lampe : l'ombre commence derrière eux
		var n := (q[(i + 1) % 4] - q[i]).orthogonal().normalized()
		front.append(n.dot(l - q[i]) > 0)
		if front[i]: out.append(Vector3(n.x, n.y, -n.dot(q[i])))
	for i in 4:                          # les deux coins que la lumière frôle
		if front[i] == front[i - 1]: continue
		var n := l.direction_to(q[i]).orthogonal()
		if n.dot(center - l) > 0: n = -n
		out.append(Vector3(n.x, n.y, -n.dot(l)))
	for i in 4:                          # les côtés opposés, agrandis : l'ombre s'arrête là
		if front[i]: continue
		var n := (q[(i + 1) % 4] - q[i]).orthogonal().normalized()
		out.append(Vector3(n.x, n.y, -n.dot(l + (q[i] - l) * (1 + t))))
	while out.size() < 6: out.append(Vector3(0, 0, -1e5))
	return out

static func _corners(center: Vector2, half: Vector2, angle := 0.0) -> PackedVector2Array:
	var q := PackedVector2Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: q.append(center + (c * half).rotated(angle))
	return q

func _cast() -> void:
	shades.clear()
	for w in panes:
		if w.shown > .5 and not (hunting and w.box.grow(20).has_point(lamp)): shades.append(shadow_of(lamp, _corners(w.box.get_center(), w.box.size / 2), PANE_T))
	for f in foes:
		if f.there(): shades.append(shadow_of(lamp, _corners(f.at, FOE_BOX * f.grown), FOE_T))
	if guarding: shades.append(shadow_of(lamp, _corners(shield_center(), SHIELD, aim.angle()), SHIELD_T))

func shield_center() -> Vector2: return at + aim * SHIELD_AT

func in_beam(p: Vector2) -> bool:
	return lamp_off <= 0 and p.distance_to(lamp) < light_reach and (absf(angle_difference(beam, (p - lamp).angle())) < cone or p.distance_to(lamp) < AURA)

func lit(p: Vector2) -> bool:
	if not in_beam(p): return false
	for s in shades:
		var inside := true
		for k in s: if k.x * p.x + k.y * p.y + k.z > 0: inside = false; break
		if inside: return false
	for o in props: if not (hunting and lamp.distance_to(Vector2(o.x + o.w / 2, o.y + o.h / 2)) < o.w / 2 + 20) and Logic.box_shade(o, lamp.x, lamp.y, p.x, p.y, 0): return false
	return true

## Une lampe fixe de la carte brûle aussi pendant un combat.
func _burnt(p: Vector2) -> bool:
	for l in _world.lamps:
		if l.off > 0 or p.distance_to(l.at) >= l.r: continue
		if props.any(func(o: Logic.Win) -> bool: return Logic.box_shade(o, l.at.x, l.at.y, p.x, p.y, 0, World.FAR)): continue
		if panes.any(func(w: Pane) -> bool: return _inside(shadow_of(l.at, _corners(w.box.get_center(), w.box.size / 2), World.FAR), p)): continue
		return true
	return false

static func _inside(s: PackedVector3Array, p: Vector2) -> bool:
	for k in s: if k.x * p.x + k.y * p.y + k.z > 0: return false
	return true

func covered() -> Pane:                  # la fenêtre sous laquelle elle se cache, ou null
	for w in panes:
		if w.shown > .5 and w.box.has_point(at): return w
	return null

# ---------- déroulé ----------

func frame(dt: float) -> void:
	var n := maxi(1, ceili(dt / .009))
	for i in n:
		_step(dt / n)
	_cast()

func _step(dt: float) -> void:
	boom -= dt
	_move_lamp(dt)
	if trap > 0: _trapped(dt); return
	_move_panes(dt)
	if won and hunting: _settle(dt); return
	if won: _leave(dt); return
	if prize_at != Vector2.INF: _collect(dt); return
	if dead > 0:
		dead -= dt
		if dead <= 0: restart_wave()
		return
	time += dt
	_move_mia(dt)
	_mend_shield(dt)
	_smash(dt)
	_swing(dt)
	_rampage(dt)
	for f in foes.duplicate(): _move_foe(f, dt)
	_expose(dt)
	_drag_trail(dt)
	if hunting: _watch(dt); if won: return
	_run_wave(dt)

## La faille se referme sur elle et la repousse. Le joueur ne peut encore rien faire.
func _trapped(dt: float) -> void:
	var dark := lamp_off > 0
	trap -= dt
	lamp_off = maxf(0, trap - TRAP_LIGHT)
	if dark and lamp_off <= 0: noise.emit(&"big"); burst = maxf(burst, .6)
	at = _clear(at.lerp(home, 1 - exp(-dt * 5)), BODY)
	if hunting:
		pause -= dt
		if trap < 2.6 and foes.is_empty(): _call_boss()
		for f in foes: f.clock = maxf(.05, f.clock - dt)
	if aim_at.distance_to(at) > 4: aim = at.direction_to(aim_at)
	_drag_trail(dt)
	if trap <= 0:
		safe_for = 1; pause = 1; noise.emit(&"wave"); spoken.emit(Texts.TRAP_HELP)
		if hunting: cue.emit(Texts.BOSS, Texts.BOSS_CUES[0], 2.6)

## La dernière est tombée : la nuit revient, l'objet luit par terre. Elle va le prendre, puis la faille s'ouvre.
func _collect(dt: float) -> void:
	dusk = minf(1, dusk + dt / 1.2)
	guard = false; guarding = false; light = 0; swing = 0; smash = 0; fury = 0; ink = full
	if taken > 0:
		taken -= dt; v = Vector2.ZERO
		if taken <= 0: won = true; burst = 1; noise.emit(&"open")
	else:
		_rush_wish = 0
		_move_mia(dt)
		if dusk == 1 and at.distance_to(prize_at) < 44:
			taken = TAKE; note = Texts.PRIZE_NOTE; burst = .5
			noise.emit(&"item"); spoken.emit(Texts.PRIZE_SPOKEN)
	_drag_trail(dt)

## Victoire : la faille s'ouvre, elle s'en va, comme à la fin d'un puzzle.
func _leave(dt: float) -> void:
	opened = minf(1, opened + dt * 1.6)
	guarding = false; swing = 0; rushing = 0; smash = 0; light = 0
	var out := exit.get_center()
	if opened == 1 and at.distance_to(out) > 26:
		v = v.lerp(at.direction_to(out) * 620, 1 - exp(-dt * 6)); at += v * dt; aim = at.direction_to(out)
	elif opened == 1:
		if gone == 0: noise.emit(&"swallow"); burst = 1
		gone = minf(1, gone + dt * 1.4)
	_drag_trail(dt)

func _run_wave(dt: float) -> void:
	_reopen -= dt
	if panes.size() < layout.size() and _reopen <= 0 and not layout.is_empty():
		_reopen = 5
		var i: int = range(layout.size()).filter(func(k: int) -> bool: return not panes.any(func(w: Pane) -> bool: return w.place == k)).pick_random()
		var s: Vector2 = layout[i][1]
		for n in 1 if hunting else 40:   # une nouvelle fenêtre s'ouvre là où il y a de la place ; dans la forêt, d'abord à son ancienne place
			var r := Rect2(layout[i][0] if n == 0 and (prize or hunting) else Vector2(randf_range(80, 1520 - s.x), randf_range(90, 840 - s.y)), s)
			if panes.any(func(w: Pane) -> bool: return w.box.grow(40 if n else 8).intersects(r)) or r.grow(60).has_point(at): continue
			if n and (layout[i][3] and not _clear_of_lamp(r) or solid.any(func(o: Logic.Win) -> bool: return r.grow(10).intersects(Rect2(o.x, o.y, o.w, o.h)))): continue
			_open(r.position, layout[i][2], s, layout[i][3], i); noise.emit(&"window")
			if hunting: panes[-1].slot = layout[i][4]
			break
	if pause > 0: pause -= dt; return
	if to_come == 0 and foes.is_empty():
		if wave == waves.size() - 1 and prize:
			prize_at = _clear(_last_fall.clamp(field.position + Vector2(120, 120), field.end - Vector2(120, 120)), 30)
			lamp_off = 1e9; burst = 1; noise.emit(&"night"); note = Texts.PRIZE_FALLS; spoken.emit(Texts.PRIZE_FALLS)
			return
		if wave == waves.size() - 1:
			won = true; burst = 1; noise.emit(&"lose" if hunting else &"open"); spoken.emit(Texts.FIGHT_WON)
			if hunting: outcome = &"won"
			return
		wave += 1; to_come = waves[wave][0]; pause = 2.6
		ink = minf(full, ink + WAVE_GAIN)
		noise.emit(&"wave"); _announce()
	elif to_come > 0 and foes.size() < waves[wave][1]: _summon(); pause = .5

func _summon() -> void:
	var f := Foe.new()
	var total: int = waves[wave][0]
	if to_come in ([1] if prize and waves[wave][6] else [[], [total / 2], [total * 2 / 3, 1]][waves[wave][6]]):      # au milieu de la vague, le second pour finir
		f.big = true; f.k = BIG; f.grown = BIG; f.hp = BIG_HP; f.clock = 1.3
	var a := (at - middle).angle() + PI + randf_range(-1.1, 1.1)      # loin d'elle
	f.at = _landing(FOE * f.k) if hunting else _clear((middle + Vector2(cos(a) * 690, sin(a) * 340)).clamp(field.position + Vector2(70, 70), field.end - Vector2(70, 70)), FOE * f.k)
	_place += 1; f.place = _place % PLACES.size()
	f.dir = f.at.direction_to(at); foes.append(f); to_come -= 1
	noise.emit(&"big" if f.big else &"alert")

## Sur la grande carte, une Sentinelle arrive toujours à l'écran, et là où l'on peut aller : ni dans un nœud, ni dans une pièce fermée.
func _landing(r: float) -> Vector2:
	var p := at
	for i in 90:
		p = middle + Vector2.from_angle(randf() * TAU) * Vector2(660, 350) * randf_range(.4, 1)
		if absf(p.distance_to(at) - 470) > (210 if i < 60 else 400) or _world.zone_at(p) > 0 or _world.shut(p): continue
		if Rect2(middle - Vector2(430, 400), Vector2(860, 230)).has_point(p): continue      # le bandeau la cacherait
		if field.grow(-70).has_point(p) and not _blocked(p, r + 6): return p
	return _clear(p.clamp(field.position + Vector2(70, 70), field.end - Vector2(70, 70)), r)

# ---------- le mini-boss ----------

## Il sort de la porte elle-même.
func _call_boss() -> void:
	var f := Foe.new()
	f.boss = true; f.big = true; f.k = BOSS; f.grown = BOSS; f.hp = BOSS_HP; f.clock = 1.2
	f.at = _clear(Vector2(exit_at().x - 175, exit_at().y - 10), BOSS_GIRTH); f.dir = Vector2.LEFT
	foes.append(f); burst = maxf(burst, .7); noise.emit(&"big")

func exit_at() -> Vector2: return _world.exit.get_center()

func boss() -> Foe:
	for f in foes: if f.boss: return f
	return null

## Ses attaques. Vrai : il est occupé, le reste de _move_foe ne le concerne pas.
func _command(f: Foe, dt: float) -> bool:
	if f.state not in [SWELL, BLOW, AWAY]: f.grown = lerpf(f.grown, f.k, 1 - exp(-dt * 9))
	match f.state:
		STALK:
			if f.clock > 0 or at.distance_to(known) > 60: return false
			var far := f.at.distance_to(at)
			var free := _open_way(f.at, at)
			if far < MAX_NEAR and (f.last != SWELL or f.stage == 0): _swell(f, MAX_WARN)
			elif f.last != AWAY and (f.stage > 0 or not free) or not free: _vanish(f, 1 if f.stage == 2 else 0)
			elif far < 620 or f.patience > 2.5: f.last = CHARGE; f.patience = 0; f.chain = f.stage; f.landed = false; _aim(f, BIG_WARN * (.8 if f.stage == 2 else 1.0))
			else: return false
			return true
		SWELL:
			f.v = Vector2.ZERO
			if f.clock <= 0: _blow(f, MAX_SIZE)
			return true
		BLOW:
			f.v = Vector2.ZERO; f.left -= dt
			f.grown = lerpf(f.small, f.wide, ease(clampf(1 - f.left / MAX_TIME, 0, 1), .4))
			_crush(f)
			if f.left > -.10: return true
			if f.chain > 0 and f.last == AWAY: _vanish(f, f.chain - 1)
			else: f.state = REST; f.clock = BOSS_AGAIN if f.landed else BOSS_REST
			return true
		AWAY:
			f.v = Vector2.ZERO
			f.grown = lerpf(.35, f.k, clampf((f.clock - AIR + .2) / .2, 0, 1))
			if f.clock > AIR_LOCK: f.spot = f.spot.lerp(_clear(at + v * .18, BOSS_GIRTH), 1 - exp(-dt * 9))
			if f.clock > 0: return true
			f.at = f.spot; f.grown = LAND_SIZE * .7
			_blow(f, LAND_SIZE)
			return true
	return false

func _swell(f: Foe, seconds: float) -> void:
	f.landed = false; f.state = SWELL; f.last = SWELL; f.warn = seconds; f.clock = seconds; f.patience = 0; f.chain = 0; f.spot = f.at; noise.emit(&"big_warn")

func _vanish(f: Foe, again: int) -> void:
	f.landed = false; f.state = AWAY; f.last = AWAY; f.warn = AIR; f.clock = AIR; f.patience = 0; f.chain = again; f.spot = f.at.lerp(at, .5); noise.emit(&"leap")

func _blow(f: Foe, size: float) -> void:
	f.state = BLOW; f.left = MAX_TIME; f.small = f.grown; f.wide = size; f.hits = false
	burst = maxf(burst, .55); noise.emit(&"crash"); noise.emit(&"smash")
	for i in 10: spark.emit(f.at + Vector2.from_angle(i * TAU / 10) * FOE_BOX * size * .8, Vector2.from_angle(i * TAU / 10), 2, 3)

## Le cadre d'une attaque : tout ce qu'il contient est touché. L'écran montre exactement ce rectangle.
static func frame_of(p: Vector2, size: float) -> Rect2: return Rect2(p - FOE_BOX * size, FOE_BOX * size * 2)

func _crush(f: Foe) -> void:
	var box := frame_of(f.at, f.grown)
	for w in panes:
		if w.struck.has(f) or not w.box.intersects(box): continue
		_shove(w, (w.box.get_center() - f.at).normalized(), 700, false); w.struck = [f]
		if not w.fixed: w.hp -= 1.5
	for o in foes: if o != f and o.there() and box.has_point(o.at): o.v = (o.at - f.at).normalized() * 700
	if f.hits or not box.grow(BODY * .4).has_point(at) or rushing > 0 or safe_for > 0: return
	f.hits = true
	var out := (at - f.at).normalized() if at != f.at else Vector2.DOWN
	if guarding and aim.dot(-out) > .3:
		var perfect := guard_for < PERFECT
		v = out * (260 if perfect else 760); burst = maxf(burst, .5)
		noise.emit(&"parry_perfect" if perfect else &"parry"); spark.emit(shield_center(), aim, 1, 24)
		if perfect: parries += 1; lamp_off = 1.8; _charge_fury(FURY_PARRY); f.left = -1; f.chain = 0; f.state = STUNNED; f.clock = STUN_PARRY * 1.6
		else: safe_for = .3; _wear(MAX_SHIELD)
		return
	f.landed = true; ink -= MAX_HIT; safe_for = .9; v = out * 900
	burst = maxf(burst, .7); noise.emit(&"hurt"); spark.emit(at, out, 0, 24)
	if ink <= 0: _die()

## Un cadenas saute : il s'arrête un instant, et appelle.
func _break_lock(f: Foe) -> void:
	f.stage += 1; f.landed = false
	_stagger(f, 1.5); f.last = STALK
	to_come += BOSS_CALL; pause = .8; ink = minf(full, ink + BOSS_GAIN)
	burst = 1; noise.emit(&"shield_break"); noise.emit(&"big"); spark.emit(f.at + Vector2(0, FOE_BOX.y * f.k), Vector2.DOWN, 1, 40)
	cue.emit(Texts.BOSS_CUES[f.stage], "", 1.7)

# ---------- la lampe appartient à l'ennemi ----------

func _move_lamp(dt: float) -> void:
	lamp_off = maxf(0, lamp_off - dt)
	lamp_a += dt * ORBIT
	blind = blind + dt if dead <= 0 and lamp_off <= 0 and at.distance_to(lamp) < BLIND and absf(angle_difference(beam, (at - lamp).angle())) > cone else maxf(0, blind - dt * 2)
	if blind > BLIND_FOR: _leap()
	if hunting: middle = middle.lerp(_framed(known), 1 - exp(-dt * 1.7)); light_reach = move_toward(light_reach, HUNT_REACH, dt * 900)
	lamp = middle + Vector2.from_angle(lamp_a) * orbit
	if _lamp_in < 1:
		if trap <= 0: _lamp_in = minf(1, _lamp_in + dt / (1.4 if hunting else 3.0))
		lamp = _lamp_from.lerp(lamp, smoothstep(0, 1, _lamp_in))
	_seen = 1.6 if light > 0 else maxf(0, _seen - dt)
	var turn: float = waves[wave][4]
	cone = move_toward(cone, waves[wave][5], dt * (.5 if hunting else .05))
	var want := (at - lamp).angle()
	if _seen <= 0:                       # elle l'a perdue : elle balaie autour du centre
		want = (middle - lamp).angle() + .85 * sin(time * .55)
		turn *= .9
	beam += clampf(angle_difference(beam, want), -turn * dt, turn * dt)

## MIA reste dans son dos : elle ferme l'œil et le rouvre de l'autre côté de l'arène, déjà tournée vers elle.
func _leap() -> void:
	spark.emit(lamp, Vector2.ZERO, 2, 18)
	blind = 0; _lamp_in = 1; lamp_a += PI; lamp_off = maxf(lamp_off, LEAP); _seen = 1.6
	lamp = middle + Vector2.from_angle(lamp_a) * orbit
	beam = (at - lamp).angle(); burst = maxf(burst, .45)
	noise.emit(&"leap"); spark.emit(lamp, Vector2.ZERO, 2, 18)

func _expose(dt: float) -> void:
	_cast()
	var side := (at - lamp).normalized().orthogonal() * BODY * .8
	light = (float(lit(at)) + float(lit(at + side)) + float(lit(at - side))) / 3
	if hunting and light < 1 and _burnt(at): light = 1
	var to_lamp := shield_center().direction_to(lamp)
	if guarding and aim.dot(to_lamp) > .3 and lit(shield_center() + to_lamp * 16): _wear(SHIELD_BURN * dt)
	if rampage > 0: light = 0
	if light > 0:
		shade_for = 0
		ink -= drain * light * dt
		_scorch -= dt * light
		if _scorch <= 0: _scorch = .22; noise.emit(&"scorch"); spark.emit(at, (at - lamp).normalized(), 0, 2)
	else:
		shade_for += dt
		if shade_for > SHADE_WAIT: ink = minf(full, ink + SHADE_GAIN * dt)
	if ink <= 0: _die()

func _die() -> void:
	ink = 0; dead = 1.3; guarding = false; burst = 1
	noise.emit(&"melt"); spoken.emit(Texts.MELTED[1]); spark.emit(at, Vector2.ZERO, 0, 40)

# ---------- fenêtres ----------

func _move_panes(dt: float) -> void:
	for w: Pane in panes.duplicate():
		w.shown = minf(1, w.shown + dt * 4)
		if w.hp <= 0:
			panes.erase(w); _reopen = 4
			spark.emit(w.box.get_center(), Vector2.ZERO, 2, 26); noise.emit(&"close")
			continue
		if w.fixed: w.v = Vector2.ZERO; continue
		if not hunting and w.box.grow(24).has_point(lamp):   # posée sur la lampe, elle éteindrait toute l'arène : la lampe la repousse
			w.v = w.v.lerp((FIELD.get_center() - lamp).normalized() * 420, 1 - exp(-dt * 6))
		if w.v.length() < 8: w.v = Vector2.ZERO; w.thrown = false; continue
		w.box.position += w.v * dt
		w.v *= exp(-PANE_DRAG * dt)
		for i in 2:                      # rebond sur les bords
			if w.box.position[i] < field.position[i]: w.box.position[i] = field.position[i]; w.v[i] = absf(w.v[i]) * .45
			if w.box.end[i] > field.end[i]: w.box.position[i] = field.end[i] - w.box.size[i]; w.v[i] = -absf(w.v[i]) * .45
		for o in solid:                  # rebond sur un tronc ou un rocher
			var c := Vector2(o.x + o.w / 2, o.y + o.h / 2)
			var d := c.clamp(w.box.position, w.box.end) - c
			if d.length() >= o.w / 2: continue
			var n := d.normalized() if d else (w.box.get_center() - c).normalized()
			w.box.position += n * (o.w / 2 - d.length())
			if w.v.dot(n) < -120: noise.emit(&"thud")
			if w.v.dot(n) < 0: w.v -= n * w.v.dot(n) * 1.45
		for o in panes:                  # une fenêtre en pousse une autre, comme au billard
			if o == w or not o.box.intersects(w.box): continue
			var cut := w.box.intersection(o.box).size
			var axis := 0 if cut.x < cut.y else 1
			var s := signf(o.box.get_center()[axis] - w.box.get_center()[axis])
			w.box.position[axis] -= s * cut[axis]
			if o.fixed:
				if w.v[axis] * s > 0: w.v[axis] *= -.45; noise.emit(&"thud")
				continue
			if w.v[axis] * s > 0:
				o.v[axis] = w.v[axis] * .85; o.thrown = w.thrown; o.struck = w.struck.duplicate()
				w.v[axis] *= .1
				noise.emit(&"thud")
		if w.thrown and w.v.length() > 190:
			for f: Foe in foes.duplicate():
				if f.there() and f not in w.struck and w.box.grow(FOE * f.k + 8).has_point(f.at):
					w.struck.append(f); w.v *= .55
					_charge_fury(FURY_HIT * 2)
					_hurt(f, 2, w.v.normalized(), 520); _stun(f, STUN)

func _shove(w: Pane, dir: Vector2, speed: float, thrown: bool) -> void:
	if not w.fixed: w.v = dir * speed; w.thrown = thrown
	w.struck = []

## Une fenêtre verrouillée ne doit jamais couvrir le chemin de la lampe : rien ne pourrait plus l'en écarter.
static func _clear_of_lamp(r: Rect2) -> bool:
	for c: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		if ((c - FIELD.get_center()) / Vector2(645, 280)).length() > 1: return false
	return true

# ---------- MIA ----------

func _move_mia(dt: float) -> void:
	safe_for -= dt; rush_rest -= dt; _since_rush += dt; _rush_wish -= dt; _slash_wish -= dt; _super_wish -= dt
	if at.distance_to(aim_at) > 4: aim = at.direction_to(aim_at)
	guarding = guard and swing <= 0 and rushing <= 0 and smash <= 0 and broken <= 0 and rampage <= 0
	guard_for = guard_for + dt if guarding else 0.0
	if rampage > 0: v = Vector2.ZERO; return
	if _rush_wish > 0 and rush_rest <= 0:
		_rush_wish = 0; rushing = RUSH_TIME; rush_rest = RUSH_TIME + RUSH_REST; rush_id += 1; spent = false
		rush_dir = aim; rush_from = at
		if swing > SWING - TOGETHER: _slash_wish = maxf(_slash_wish, dt * 2)      # le clic est arrivé juste avant
		swing = 0
		noise.emit(&"rush"); spark.emit(at, -rush_dir, 0, 10)
	if rushing > 0:
		rushing -= dt; _since_rush = 0
		v = rush_dir * (RUSH_SPEED if rushing > 0 else SPEED)
		_ram()
	else:
		var goal := steer.limit_length(1) * (GUARD_SPEED if guarding else SPEED)
		v = v.lerp(goal, 1 - exp(-dt * (16 if v.length() < SPEED * 1.15 else 7)))
	at += v * dt
	at = _clear(at, BODY).clamp(field.position + Vector2(BODY, BODY), field.end - Vector2(BODY, BODY))

## La ruée blesse et écarte ce qu'elle traverse, et coupe une annonce tant que la direction n'est pas fixée.
func _ram() -> void:
	for f: Foe in foes.duplicate():
		if f.rush_seen == rush_id or not f.there() or f.at.distance_to(at) > FOE * f.k + BODY + 14: continue
		f.rush_seen = rush_id
		var aside := rush_dir.orthogonal() * (1.0 if rush_dir.cross(f.at - at) < 0 else -1.0)
		_charge_fury(FURY_HIT); spark.emit(f.at, rush_dir, 3, 1); burst = maxf(burst, .18)
		if f.state == AIM and f.clock > LOCK and not f.big: _stagger(f, STAGGER)
		_hurt(f, RUSH_HIT, (rush_dir + aside).normalized(), 460)

func _smash(dt: float) -> void:
	if not spent and _slash_wish > 0 and rampage <= 0 and _since_rush < TOGETHER:
		spent = true; _slash_wish = 0; smash = SMASH_TIME; smash_id += 1
		rush_rest = SMASH_REST; swing_rest = SMASH_TIME + .12; burst = maxf(burst, .4)
		noise.emit(&"smash")
	if smash <= 0: return
	smash -= dt; safe_for = maxf(safe_for, .15)
	for f: Foe in foes.duplicate():
		var d := f.at - at
		if f.smash_seen == smash_id or not f.there() or d.length() > SMASH_REACH + FOE * f.k: continue
		f.smash_seen = smash_id
		_charge_fury(FURY_HIT); spark.emit(f.at - d.normalized() * FOE * f.k * .5, d.normalized(), 3, 2)
		_hurt(f, SMASH_HIT, d.normalized(), 760); _stun(f, STUN)
	for w in panes:
		var near := at.clamp(w.box.position, w.box.end)
		if w.struck.has(-1000 - smash_id) or at.distance_to(near) > SMASH_REACH * .9: continue
		var out := (w.box.get_center() - at).normalized()
		_shove(w, out if out else aim, 1050, true)
		w.struck = [-1000 - smash_id]
		noise.emit(&"locked" if w.fixed else &"window")
		if not w.fixed: spark.emit(near, out, 1, 5)

## Le bouclier s'use à la lumière et sous les coups. Vidé, il se brise.
func _wear(cost: float) -> void:
	shield -= cost
	if shield > 0: return
	shield = 0; broken = SHIELD_BROKEN; guarding = false; burst = maxf(burst, .5)
	noise.emit(&"shield_break"); spark.emit(shield_center(), aim, 2, 24)

func _mend_shield(dt: float) -> void:
	if broken > 0:
		broken -= dt; shield = SHIELD_HP * (1 - maxf(0, broken) / SHIELD_BROKEN)
		if broken <= 0: noise.emit(&"shield_back")
	elif not guarding: shield = minf(SHIELD_HP, shield + SHIELD_HP / SHIELD_BACK * dt)

func _charge_fury(gain: float) -> void:
	if rampage > 0 or fury >= FURY: return
	fury = minf(FURY, fury + gain); _fury_wait = FURY_WAIT
	if fury >= FURY: noise.emit(&"ready")

## « Select all, delete » : tout ce qui est dans la sélection est figé, puis frappé six fois. MIA ne craint rien pendant ce temps.
func _rampage(dt: float) -> void:
	_fury_wait -= dt
	if _fury_wait <= 0 and fury < FURY: fury = maxf(0, fury - FURY_FALL * dt)
	if rampage <= 0:
		if _super_wish <= 0 or fury < FURY: return
		_super_wish = 0; fury = 0; beats = 0; super_at = at; swing = 0; rushing = 0; smash = 0
		rampage = SUPER_DRAW + SUPER_BEAT * SUPER_HITS + .12
		safe_for = rampage + .5; lamp_off = maxf(lamp_off, rampage + .6)
		marked = foes.filter(func(f: Foe) -> bool: return f.there() and Rect2(at - SUPER_BOX, SUPER_BOX * 2).grow(FOE).has_point(f.at))
		noise.emit(&"super"); burst = maxf(burst, .5)
	rampage -= dt
	var t := SUPER_DRAW + SUPER_BEAT * SUPER_HITS + .12 - rampage
	if beats < SUPER_HITS and t > SUPER_DRAW + SUPER_BEAT * beats:
		beats += 1
		for f: Foe in marked.duplicate():
			_hurt(f, 1, Vector2.from_angle(randf() * TAU), 0)
			if f.hp <= 0: marked.erase(f)
		burst = maxf(burst, .25)
		noise.emit(StringName("super_hit_%d" % beats))
	if rampage <= 0:
		for f in marked: _stun(f, STUN); f.v = (f.at - at).normalized() * 620
		marked.clear()
		boom = .12; burst = 1; noise.emit(&"super_end"); spark.emit(at, Vector2.ZERO, 1, 40)

func _swing(dt: float) -> void:
	swing_rest -= dt; _combo_t -= dt
	if _slash_wish > 0 and swing_rest <= 0 and rushing <= 0 and rampage <= 0:
		_slash_wish = 0
		combo = (combo + 1) % 3 if _combo_t > 0 else 0
		_combo_t = .55
		swing = SWING; swing_rest = SWING_REST if combo < 2 else SWING_REST + .16
		swing_id += 1; swing_side = -swing_side
		v += aim * (240 if combo < 2 else 420)
		noise.emit(&"slash" if combo < 2 else &"slash_heavy")
		_startle()
	if swing <= 0: return
	swing -= dt
	var heavy := combo == 2
	var reach := REACH * (1.2 if heavy else 1.0)
	for f: Foe in foes.duplicate():
		if f.swing_seen == swing_id or not f.there(): continue
		var d := f.at - at
		if d.length() < reach + FOE * f.k and (d.length() < FOE * f.k + BODY or absf(aim.angle_to(d)) < ARC):
			f.swing_seen = swing_id
			_charge_fury(FURY_HIT)
			if hit_id != swing_id:       # un seul recul par coup, même s'il en touche plusieurs
				hit_id = swing_id; v -= aim * RECOIL * (1.3 if heavy else 1.0)
			spark.emit(f.at - d.normalized() * FOE * f.k * .5, aim, 3, 2 if heavy else 1)
			_hurt(f, (2 if heavy else 1) + (1 if f.state == STUNNED else 0), aim, 620 if heavy else 300)
	for w in panes:                      # l'épée lance aussi les fenêtres, même celle qui l'abrite
		if w.struck.has(-swing_id): continue
		var near := at.clamp(w.box.position, w.box.end)
		if w.box.has_point(at) or at.distance_to(near) < reach and absf(aim.angle_to(near - at)) < ARC * .8:
			_shove(w, aim, 1050 if heavy else 720, true)
			w.struck = [-swing_id]
			noise.emit(&"locked" if w.fixed else &"window")
			if not w.fixed: spark.emit(near, aim, 1, 5)

## Elles voient partir l'épée : l'une d'elles s'écarte d'un pas, puis contre-attaque.
func _startle() -> void:
	for f in foes:
		var d := f.at - at
		if f.state != STALK or f.big or f.slip_rest > 0 or d.length() > REACH + FOE + 25 or absf(aim.angle_to(d)) > ARC or randf() > SLIP_CHANCE: continue
		f.slip = SLIP; f.slip_rest = SLIP_REST; f.clock = SLIP + .05; f.near_for = 0
		f.v = d.normalized().rotated((1.0 if randf() < .5 else -1.0) * 1.15) * SLIP_SPEED
		return

func _drag_trail(dt: float) -> void:
	var p := at
	for i in trail.size():
		trail[i] = trail[i].lerp(p, minf(1, dt * (45 if i == 0 else 22)))
		p = trail[i]
	trail[0] = at

# ---------- Sentinelles ----------

func _hurt(f: Foe, damage: int, dir: Vector2, push: float) -> void:
	var frozen := f.frozen()
	f.hp -= damage * (BOSS_FROZEN if frozen else 1); f.flash = .12
	if f.boss: f.v += dir * push * .08
	elif f.state != CHARGE: f.v = dir * push * (.25 if f.big else 1.0)
	f.hold = 0.0 if f.boss else HOLD if damage < 2 else HOLD_HEAVY; burst = maxf(burst, .12)
	noise.emit(&"hit"); spark.emit(f.at, dir, 1, 22 if frozen else 9)
	if f.boss and f.hp > 0 and f.stage < BOSS_LOCKS - 1 and f.hp <= BOSS_HP - (f.stage + 1) * BOSS_HP / BOSS_LOCKS: _break_lock(f)
	if f.big and not f.boss and not f.raging and f.hp > 0 and f.hp <= BIG_HP * BIG_RAGE:
		f.raging = true; noise.emit(&"big"); burst = maxf(burst, .5)
	if f.hp > 0:                         # frappée sans être assommée, elle riposte
		if f.state == STALK: f.clock = minf(f.clock, .12); f.patience = 9
		return
	foes.erase(f); _last_fall = f.at
	if f.carry: dropped = f.at
	_charge_fury(FURY_KILL * (4 if f.big else 1))
	if f.boss:                           # sans lui, plus personne ne tient la porte
		for o in foes: o.hp = 0; spark.emit(o.at, Vector2.ZERO, 2, 16)
		foes.clear(); to_come = 0; burst = 1; noise.emit(&"crash")
		for i in 4: spark.emit(f.at + Vector2.from_angle(i * TAU / 4) * 60, Vector2.ZERO, 2, 30)
	if f.big:                            # sans lui, les autres se figent un instant
		for o in foes: if o.state != ARRIVE: _stun(o, STUN_PARRY)
		lamp_off = maxf(lamp_off, 1.8); ink = minf(full, ink + 20); spark.emit(f.at, Vector2.ZERO, 2, 40)
	ink = minf(full, ink + KILL_GAIN); burst = .35
	noise.emit(&"kill"); spark.emit(f.at, dir, 1, 34)

func _stun(f: Foe, seconds: float) -> void:
	if f.boss and (f.poise > 0 or f.state in [BLOW, AWAY]): return
	if f.poise > 0: _stagger(f, minf(seconds, STAGGER)); return
	f.landed = false; f.state = STUNNED; f.clock = seconds; f.poise = (BOSS_POISE if f.boss else POISE) + seconds; f.snap = false

## Repoussée, mais pas assommée : l'épée ne lui fait pas plus mal.
func _stagger(f: Foe, seconds: float) -> void:
	f.state = REST; f.clock = seconds; f.snap = false

func _move_foe(f: Foe, dt: float) -> void:
	if f.hp <= 0: return
	f.flash = maxf(0, f.flash - dt)
	if f in marked: return
	if f.hold > 0: f.hold -= dt; return
	f.clock -= dt; f.poise -= dt
	if f.boss and _command(f, dt): return
	f.slip -= dt; f.slip_rest -= dt
	var there := at if not hunting or lost < UNSEEN else known      # hors de vue, elles vont là où elles l'ont vue
	var to := there - f.at
	var ahead := to + v.limit_length(SPEED) * LEAD
	match f.state:
		ARRIVE:
			if f.clock <= 0: f.state = STALK; f.clock = randf_range(.2, .5)
		STALK:
			# elle vise la place opposée à la lampe : MIA se retrouve entre la lumière et le coup
			# mais si le bouclier est levé, elle passe dans son dos
			var back := (-aim if guarding else (there - lamp).normalized()).rotated(PLACES[f.place] * (.6 if guarding else 1.0))
			var spot := _clear((there + back * ((250 if there == at else 90) + 45 * (f.place % 2))).clamp(field.position + Vector2(45, 45), field.end - Vector2(45, 45)), _girth(f))
			var go := f.at.direction_to(spot) * (BOSS_SPEED if f.boss else BIG_SPEED if f.big else FOE_SPEED) * minf(1, f.at.distance_to(spot) / 40)
			f.look_in -= dt
			if f.look_in <= 0: f.look_in = .12; f.round = not _open_way(f.at, spot)
			if f.round:
				var d := _way_round(f.at)
				if d: go = d * (BOSS_SPEED if f.boss else BIG_SPEED if f.big else FOE_SPEED)
			if to.length() < SNAP_NEAR * f.k: go *= .15          # elle tient tête au lieu de fuir
			for o in foes:
				if o != f and o.at.distance_to(f.at) < 45 * (f.k + o.k): go += (f.at - o.at).normalized() * 110
			if f.slip <= 0: f.v = f.v.lerp(go, 1 - exp(-dt * FOE_TURN))
			f.dir = f.dir.slerp(to.normalized(), minf(1, dt * 8)) if to.length() > 1 else f.dir
			f.patience += dt
			f.near_for = f.near_for + dt if to.length() < SNAP_NEAR * f.k else 0.0
			if f.boss: f.near_for = 0
			if f.near_for > SNAP_AFTER and covered() == null and there == at:
				f.near_for = 0; f.snap = true; f.chain = 0
				_aim(f, SNAP_WARN)
				return
			var busy := foes.filter(func(o: Foe) -> bool: return o.state in [AIM, CHARGE]).size()
			var hidden := covered() != null
			if not f.boss and there == at and f.clock <= 0 and busy < waves[wave][2] and (to.length() < 470 or f.patience > FED_UP) and (not hidden or f.patience > 1.8):
				f.patience = 0; f.chain = BIG_CHAIN if f.big else waves[wave][3] - 1
				_aim(f, (BIG_WARN if f.big else WARN) * (.7 if f.raging else 1.0))
		AIM:
			f.v *= exp(-dt * 9)
			if f.clock > LOCK: f.dir = f.dir.slerp((to if f.snap else ahead).normalized(), minf(1, dt * 18)) if to.length() > 1 else f.dir
			if f.clock <= 0: f.state = CHARGE; f.left = reach_of(f); noise.emit(&"charge")
		CHARGE:
			var speed := BIG_CHARGE if f.big else CHARGE_SPEED
			f.v = f.dir * speed
			f.left -= speed * dt
			if f.left <= 0:
				if f.chain > 0: f.chain -= 1; _aim(f, (BIG_WARN_AGAIN if f.big else WARN_AGAIN) * (.7 if f.raging else 1.0))
				else: f.state = REST; f.clock = BOSS_AGAIN if f.landed else BIG_REST if f.big else RECOVER; f.snap = false
		REST, STUNNED:
			f.v *= exp(-dt * 6)
			if f.clock <= 0: f.state = STALK; f.clock = randf_range(.15, .55)
	f.at += f.v * dt
	var kept := f.at.clamp(field.position + Vector2.ONE * _girth(f), field.end - Vector2.ONE * _girth(f))
	if kept != f.at and f.state == CHARGE: _stagger(f, STAGGER * (2 if f.big else 1)); f.v = -f.dir * 200; noise.emit(&"thud"); burst = maxf(burst, .1)
	f.at = kept
	_bump_solid(f)
	_bump_panes(f)
	if f.state == CHARGE: _charge_contacts(f)

func _girth(f: Foe) -> float: return BOSS_GIRTH if f.boss else FOE * f.k

## Rien entre a et b ? Un regard tous les 30 px.
func _open_way(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 30)
	for i in range(1, n + 1): if _blocked(a.lerp(b, float(i) / n), FOE * .6): return false
	return true

func _blocked(p: Vector2, r: float) -> bool:
	for w in panes: if w.box.grow(r).has_point(p): return true
	for o in solid: if p.distance_to(Vector2(o.x + o.w / 2, o.y + o.h / 2)) < o.w / 2 + TRUNK + r: return true
	for a in ducts: if World._to_line(p, a) < a[4] + r: return true
	return false

## La direction à prendre pour contourner : de maille en maille, vers MIA. Le plan est refait quatre fois par seconde, si besoin.
func _way_round(p: Vector2) -> Vector2:
	if time - _plan_at > .25 or time < _plan_at:
		_plan_area = Rect2((known - Vector2(800, 440)).snappedf(STEP), Vector2(1600, 880)).intersection(field) if hunting else field
	var nx := int(_plan_area.size.x / STEP)
	var ny := int(_plan_area.size.y / STEP)
	if time - _plan_at > .25 or time < _plan_at:
		_plan_at = time
		_plan.resize(nx * ny); _plan.fill(-1)
		for i in nx * ny:
			@warning_ignore("integer_division")
			if _blocked(_plan_area.position + Vector2(i % nx + .5, i / nx + .5) * STEP, FOE * .9): _plan[i] = -2
		var first := Vector2i((((known if hunting else at) - _plan_area.position) / STEP).clamp(Vector2.ZERO, Vector2(nx - 1, ny - 1)))
		var todo := PackedInt32Array([first.y * nx + first.x])
		_plan[todo[0]] = 0
		var h := 0
		while h < todo.size():
			var c := todo[h]; h += 1
			for n: int in [c - 1 if c % nx else -1, c + 1 if c % nx < nx - 1 else -1, c - nx, c + nx]:
				if n >= 0 and n < _plan.size() and _plan[n] == -1: _plan[n] = _plan[c] + 1; todo.append(n)
	var me := Vector2i(((p - _plan_area.position) / STEP).clamp(Vector2.ZERO, Vector2(nx - 1, ny - 1)))
	var best := _plan[me.y * nx + me.x]
	if best < 0: best = 1 << 20
	var to := Vector2.ZERO
	for j in range(maxi(0, me.y - 1), mini(ny, me.y + 2)):
		for i in range(maxi(0, me.x - 1), mini(nx, me.x + 2)):
			var v := _plan[j * nx + i]
			if v < 0 or v >= best or i != me.x and j != me.y and (_plan[me.y * nx + i] < 0 or _plan[j * nx + me.x] < 0): continue
			best = v; to = p.direction_to(_plan_area.position + Vector2(i + .5, j + .5) * STEP)
	return to

func _aim(f: Foe, seconds: float) -> void:
	f.state = AIM; f.warn = seconds; f.clock = seconds; noise.emit(&"big_warn" if f.big else &"warn")

static func reach_of(f: Foe) -> float: return SNAP_LENGTH if f.snap else BIG_LENGTH if f.big else CHARGE_LENGTH

## Un tronc ou un rocher : une charge s'y écrase, même celle du super-sbire ; sinon elle le contourne.
func _bump_solid(f: Foe) -> void:
	if not f.there() or solid.is_empty() and ducts.is_empty(): return
	var free := _clear(f.at, _girth(f))
	if free == f.at: return
	var n := (free - f.at).normalized()
	f.at = free
	if f.state == CHARGE and f.dir.dot(n) < -.5:
		_stagger(f, STAGGER * (2 if f.big else 1)); f.v = n * 240
		burst = maxf(burst, .2); noise.emit(&"crash"); spark.emit(f.at - n * FOE * f.k, n, 2, 12)
	elif f.state == STALK: f.v += n.orthogonal() * signf(n.orthogonal().dot(f.v)) * 14      # elle glisse le long

func _bump_panes(f: Foe) -> void:
	var size := FOE * f.k
	for w in panes:
		if w.shown < .5 or not f.there(): continue
		var near := f.at.clamp(w.box.position, w.box.end)
		var d := f.at - near
		if d.length() >= size: continue
		if f.boss and f.state != CHARGE:     # il écarte les fenêtres en marchant
			if w.v.length() < 200 and not w.fixed: _shove(w, (w.box.get_center() - f.at).normalized(), 300, false)
			continue
		if f.state == CHARGE and f.big and not w.fixed:      # le super-sbire passe à travers
			if f in w.struck: continue
			_shove(w, f.dir, 760, false); w.struck = [f]
			w.hp -= 1.5; burst = maxf(burst, .25)
			noise.emit(&"crash"); spark.emit(near, f.dir, 2, 20)
			continue
		if f.state == CHARGE:            # elle s'écrase dans la fenêtre : l'abri a servi, mais il glisse et s'abîme
			_shove(w, f.dir, 560, false)
			w.hp -= 1
			_stagger(f, STAGGER * (2 if f.big else 1)); f.v = -f.dir * 260
			burst = maxf(burst, .2)
			noise.emit(&"crash"); spark.emit(near, -f.dir, 2, 14)
		if d == Vector2.ZERO:            # entièrement dedans : on sort par le côté le plus proche
			var c := f.at - w.box.get_center()
			var room := w.box.size / 2 - c.abs()
			var axis := 0 if room.x < room.y else 1
			f.at[axis] += (room[axis] + size) * (1.0 if c[axis] >= 0 else -1.0)
		else: f.at = near + d.normalized() * size

func _charge_contacts(f: Foe) -> void:
	for o in foes:                       # une charge mal placée renverse aussi ses semblables
		if o != f and o.there() and not o.boss and o.state != CHARGE and o.at.distance_to(f.at) < FOE * (f.k + o.k):
			_hurt(o, 1, f.dir, 420)
			if not o.big: _stagger(o, STAGGER)
			if f.big: continue
			_stagger(f, STAGGER); f.v = -f.dir * 200
			return
	var d := f.at - at
	if guarding and d.length() < SHIELD_AT + FOE * f.k + 14 and absf(aim.angle_to(d)) < GUARD_ANGLE:
		var perfect := guard_for < PERFECT
		if perfect: _stun(f, STUN_PARRY)
		else: _stagger(f, BOSS_REST if f.boss else STAGGER)
		f.v = d.normalized() * (560 if perfect else 380)
		v -= d.normalized() * (160 if perfect else 420)
		f.hold = HOLD_HEAVY if perfect else HOLD; burst = maxf(burst, .4 if perfect else .15)
		noise.emit(&"parry_perfect" if perfect else &"parry"); spark.emit(shield_center(), aim, 1, 22 if perfect else 10)
		if perfect: parries += 1; lamp_off = 1.8; _charge_fury(FURY_PARRY)      # la lampe vacille : un moment d'ombre pour attaquer
		else: _wear(BIG_SHIELD_HIT if f.big else SHIELD_HIT)
		return
	if d.length() < FOE * f.k + BODY and rushing <= 0 and safe_for <= 0 and covered() == null:
		f.landed = true; ink -= SNAP_HIT if f.snap else BIG_HIT if f.big else HIT_COST; safe_for = .8; v = f.dir * 620
		burst = maxf(burst, .6)
		noise.emit(&"hurt"); spark.emit(at, f.dir, 0, 20)
		if ink <= 0: _die()
