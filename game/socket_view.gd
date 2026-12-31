extends "res://world_view.gd"
## Le colisée à l'écran. Le décor et le public sont peints par socket_board.gd, qui lit ici où en est le spectacle.

var eyes := 0.0                          # les yeux s'ouvrent, de gauche à droite : 0 à 1
var cheer := 0.0
var shut := 0.0                          # la grille de l'entrée : 1, fermée
var way_out := 0.0                       # celle de la sortie : 1, ouverte
var left := 0.0                          # les gradins se vident
var hot := 0.0                           # le trou qu'il laisse dans le processeur rougeoie

func begin() -> void: Strikes.sheet(); eyes = 0; cheer = 0; shut = 0; way_out = 0; left = 0; hot = 0; keeper = Keeper.new()

## Elle revient après sa victoire : la carcasse est là, les gradins sont vides, la sortie est ouverte.
func after() -> void: begin(); eyes = 1; shut = 1; way_out = 1; left = 1; keeper.lie(Socket.CENTER + Vector2(210, 110))

func step(dt: float) -> void:
	super(dt)
	hot = move_toward(hot, 0, dt / 5)
	if fight:
		var since := fight.trap_long - fight.trap if fight.trap > 0 else 99.0
		var again := fight.trap_long < Fight.TRAP
		if again and shut == 0: eyes = 1
		shut = minf(1, shut + dt * 5) if since > .35 or again else 0.0
		if since > 1.0: eyes = minf(1, eyes + dt / 1.2)
		cheer = maxf(fight.cheer, move_toward(cheer, 0, dt))
		var b := fight.boss()
		if b and b.state == Fight.ARRIVE and Fight.waking(b) > Fight.TORN: hot = 1
		if fight.dusk == 0: return
	cheer = 0; way_out = minf(1, way_out + dt * .8); left = minf(1, left + dt / 3)

func power() -> float: return world.process() / (World.PROCESS * Texts.PROGRAMS.size())

func send_world(m: ShaderMaterial, still: bool) -> void:
	super(m, still)
	m.set_shader_parameter("world_size", Vector2(1602, 900))      # 534 x 300 points de 3 unités
	m.set_shader_parameter("ambient", Vector3(.94, .92, 1.0))

func _send_calm(m: ShaderMaterial, still: bool) -> void:
	super(m, still)
	keeper.send(m, null, shift)

## Vaincu, il reste là, par terre.
func _forget() -> void: if keeper.wreck > 0: keeper.wreck = maxf(keeper.wreck, 1.2)

func _breakpoint(_p: Vector2, _on: bool) -> void: pass
func _gate() -> void: if way_out > .5: super()
