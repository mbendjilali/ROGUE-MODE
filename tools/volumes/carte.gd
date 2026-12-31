extends RefCounted
## Essai : une clairière de Thread Forest, inventée pour montrer trois hauteurs de sol. Tout est en unités de l'écran (HERE est son coin).
## Les falaises regardent le joueur et sont rangées du haut vers le bas de l'écran : on voit chaque paroi de face.

const HERE := Vector2(400, 400)
const SIZE := Vector2(2400, 1700)
const FIR := 0                             # un sapin : des jupes de fils, étage par étage
const WIDE := 1                            # l'arbre du jeu, levé sur son tronc
## Un arbre : pied, rayon du tronc au sol (la règle de l'ombre), forme, hauteur du tronc, rayon et hauteur du feuillage, couleur (board.CROWNS).
const TREES := [
	# l'étage du haut
	[Vector2(-30, 330), 34, FIR, 30, 92, 300, 3], [Vector2(70, 232), 26, FIR, 26, 74, 250, 1], [Vector2(165, 300), 30, WIDE, 185, 84, 70, 3], [Vector2(262, 216), 24, WIDE, 170, 70, 60, 0], [Vector2(360, 212), 22, FIR, 26, 62, 230, 3], [Vector2(470, 232), 26, WIDE, 190, 80, 66, 3], [Vector2(575, 208), 22, FIR, 24, 64, 240, 1], [Vector2(690, 226), 26, WIDE, 180, 78, 64, 2], [Vector2(800, 210), 22, FIR, 24, 62, 230, 3], [Vector2(905, 236), 28, WIDE, 190, 84, 70, 3], [Vector2(1020, 208), 22, FIR, 24, 64, 236, 3], [Vector2(1270, 226), 26, WIDE, 180, 76, 64, 1], [Vector2(1370, 212), 24, FIR, 26, 68, 250, 3], [Vector2(1470, 290), 30, FIR, 28, 82, 280, 1], [Vector2(1590, 330), 34, WIDE, 200, 100, 80, 3],
	# l'étage du milieu
	[Vector2(-10, 600), 34, FIR, 28, 92, 290, 1], [Vector2(86, 520), 28, FIR, 24, 72, 240, 3], [Vector2(190, 600), 28, WIDE, 150, 74, 64, 3], [Vector2(300, 520), 24, WIDE, 150, 62, 56, 0], [Vector2(390, 585), 22, FIR, 18, 54, 180, 3], [Vector2(1010, 590), 24, WIDE, 150, 62, 56, 3], [Vector2(1255, 610), 22, FIR, 18, 54, 180, 1], [Vector2(1440, 560), 28, FIR, 24, 74, 240, 3], [Vector2(1530, 480), 26, WIDE, 160, 72, 62, 2], [Vector2(1600, 610), 34, FIR, 28, 94, 290, 1],
	# l'étage du bas
	[Vector2(20, 850), 34, FIR, 24, 88, 240, 3], [Vector2(110, 960), 32, FIR, 24, 84, 230, 3], [Vector2(330, 960), 30, WIDE, 120, 78, 60, 3], [Vector2(720, 860), 24, FIR, 20, 60, 190, 3], [Vector2(1190, 905), 28, FIR, 22, 70, 210, 3], [Vector2(1090, 990), 28, FIR, 22, 72, 220, 1], [Vector2(1530, 850), 32, FIR, 24, 86, 240, 3], [Vector2(1450, 960), 32, WIDE, 120, 84, 64, 3], [Vector2(620, 985), 28, FIR, 20, 70, 200, 3]]
## Un buisson : une petite couronne posée par terre.
const BUSHES := [[Vector2(392, 250), 20, 1], [Vector2(770, 262), 22, 3], [Vector2(1240, 330), 22, 3], [Vector2(585, 610), 20, 3], [Vector2(1120, 625), 24, 1], [Vector2(560, 800), 22, 3], [Vector2(1300, 850), 22, 2], [Vector2(150, 740), 20, 1]]
## Le sentier : il monte d'étage en étage, et montre les escaliers.
const PATH := [Vector2(-60, 800), Vector2(190, 790), Vector2(360, 812), Vector2(485, 775), Vector2(485, 640), Vector2(560, 545), Vector2(700, 470), Vector2(900, 450), Vector2(1060, 560), Vector2(1155, 540), Vector2(1155, 400), Vector2(1080, 320), Vector2(900, 312), Vector2(640, 300), Vector2(380, 316)]
## Les threads morts : gris, sans réponse. Un faucheur s'occupe de chacun.
const DEAD := [7, 20, 28]
## Les faucheurs : l'arbre, où ils coupent, où ils portent ce qu'ils ont coupé.
const REAPERS := [[7, Vector2(632, 262), Vector2(505, 268)], [20, Vector2(964, 618), Vector2(1080, 512)], [28, Vector2(764, 884), Vector2(640, 905)]]
## Les fils tendus d'un arbre à l'autre : le courrier y passe.
const LINES := [[3, 5], [9, 11], [17, 19], [19, 22], [26, 28], [30, 33]]
const LAMPS := [[Vector2(790, 590), 150], [Vector2(960, 800), 165]]

static func on_path(p: Vector2) -> float:
	var d := INF
	for i in PATH.size() - 1: d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, PATH[i], PATH[i + 1])))
	return d

## La même chose, écrite comme threads.json : le jeu la lit sans savoir que c'est un essai.
static func write(path: String) -> String:
	var at := func(p: Vector2) -> Array: return [p.x + HERE.x, p.y + HERE.y]
	var props := []; for t: Array in TREES: var p: Array = at.call(t[0]); props.append({kind = "tree", x = p[0], y = p[1], r = t[1]})
	for b: Array in BUSHES: var p: Array = at.call(b[0]); props.append({kind = "bush", x = p[0], y = p[1], r = b[1]})
	var lamps := LAMPS.map(func(l: Array) -> Dictionary: var p: Array = at.call(l[0]); return {x = p[0], y = p[1], r = l[1]})
	var win: Array = at.call(Vector2(600, 392))
	var d := {size = [SIZE.x, SIZE.y], walls = [], props = props, lamps = lamps, wins = [{file = "ticket", x = win[0] + 660, y = win[1] + 40, w = 290, h = 170}], knots = [], saves = [at.call(Vector2(190, 780))], exit = [0, 0, 1, 1], links = [], breakers = [], patrols = [],
		rooms = [{box = [0, 0, 1, 1], by = ""}], eye = {nodes = [], roads = []}, traces = [{id = "chat", at = at.call(Vector2(350, 330))}], sorters = [], lanes = []}
	var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
	return path
