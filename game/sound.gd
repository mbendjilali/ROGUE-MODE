extends Node
## Musique et bruitages. La musique suit la partie : figée, il ne reste presque que la basse ; en marche, le rythme ;
## près de la sortie, la mélodie.

const STEMS := ["bass", "arp", "lead", "hat"]
const LEAD_AFTER := 10.0                 # la mélodie attend quatre mesures

var volume := .7: set = set_volume
var _music := AudioStreamPlayer.new()
var _mix := AudioStreamSynchronized.new()
var _gain := [1.0, 1.0, .0001, 1.0]
var _filter := AudioEffectLowPassFilter.new()
var _cut := 9000.0
var _hush := 0.0                         # après une victoire, la musique reste étouffée un instant
var _played := 0.0
var _players := {}
var _rub := AudioStreamPlayer.new()
var _hum := AudioStreamPlayer.new()
var _rub_gain := 0.0
var _rub_target := 0.0
var _hum_gain := 0.0
var _making := -1

func _ready() -> void:
	for n in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	_filter.cutoff_hz = _cut
	_filter.resonance = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), _filter)
	set_volume(volume)
	_mix.stream_count = 4
	for i in 4: _mix.set_sync_stream(i, load("res://music/%s.wav" % STEMS[i]))
	_music.stream = _mix
	_music.bus = &"Music"
	add_child(_music)
	for p: AudioStreamPlayer in [_rub, _hum]: p.bus = &"Effects"; p.volume_linear = 0; add_child(p)
	_making = WorkerThreadPool.add_task(func() -> void: _install.call_deferred(Synth.all(), Synth.rub(), Synth.hum()))
	_music.play()

func _exit_tree() -> void:               # ne pas quitter pendant la fabrication des bruitages
	if _making >= 0: WorkerThreadPool.wait_for_task_completion(_making); _making = -1

func _install(all: Dictionary, rub: AudioStreamWAV, hum: AudioStreamWAV) -> void:
	for n: StringName in all:
		_players[n] = []
		for s: AudioStreamWAV in all[n]:
			var p := AudioStreamPlayer.new()
			p.stream = s; p.bus = &"Effects"; p.max_polyphony = 3
			add_child(p)
			_players[n].append(p)
	if _making >= 0: WorkerThreadPool.wait_for_task_completion(_making); _making = -1
	_rub.stream = rub; _rub.play()
	_hum.stream = hum; _hum.play()

func set_volume(v: float) -> void:
	volume = v
	if AudioServer.get_bus_index("Music") < 0: return
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Music"), .6 * v)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Effects"), 1.3 * v)

func play(n: StringName) -> void:
	if _players.has(n): _players[n].pick_random().play()
	if n == &"swallow": _hush = 1.25; _cut = 3500; _rub_gain = 0; _rub_target = 0; _hum_gain = 0

## Un geste de la souris sur l'objet tenu.
func dragged(game: Game, speed: float) -> void:
	if game.held == Game.LAMP: _hum.pitch_scale = (82 + 138 * (1 - game.s.lamp_y / Logic.H) + 40 * game.s.lamp_x / Logic.W) / 110
	else: _rub_target = minf(.09, speed * .006)

## Combat : toutes les couches, trois demi-tons plus haut donc un peu plus vite. La lumière étouffe le son.
func follow_fight(f: Fight, dt: float) -> void:
	_music.pitch_scale = 1.1892
	_rub_gain = 0; _rub.volume_linear = 0; _hum_gain = 0; _hum.volume_linear = 0
	var calm := f.won or f.dead > 0
	_layer(0, 1.0, dt, .1)
	_layer(1, .3 if calm else .95, dt, .25)
	_layer(2, .0001 if calm else 1.1 if f.pause <= 0 else .5, dt, .25)
	_layer(3, .0001 if calm else 1.3, dt, .1)
	_cut = _to(_cut, 420.0 if f.dead > 0 else 1500.0 if f.light > .3 else 9000.0, dt, .08)
	_filter.cutoff_hz = _cut

func follow(game: Game, dt: float) -> void:
	_music.pitch_scale = 1.0
	_played += dt
	_rub_gain = _to(_rub_gain, _rub_target, dt, .03)
	_rub_target = _to(_rub_target, 0, dt, .05)
	_rub.volume_linear = _rub_gain
	_hum_gain = _to(_hum_gain, .035 if game.dragging and game.held == Game.LAMP else 0.0, dt, .06)
	_hum.volume_linear = _hum_gain
	if _hush > 0:
		_hush -= dt
		_cut = maxf(110, _cut * pow(110.0 / 3500, dt / .35))
		_filter.cutoff_hz = _cut
		return
	var held := game.dragging
	var out := game.s.exit.get_center()
	var from := game.s.start.get_center()
	var near := clampf(1 - Vector2(game.x, game.y).distance_to(out) / from.distance_to(out), 0, 1)
	var walking := Vector2(game.vx, game.vy).length() > 30
	_layer(0, .75 if held else 1.0, dt, .25)
	_layer(1, .18 if held else .55 + .45 * near, dt, .25)
	_layer(2, .0001 if held else 1.1 if game.can_exit else .30 + .5 * near if _played > LEAD_AFTER else .0001, dt, .3)
	_layer(3, .0001 if held else 1.15 if walking else .35, dt, .08)
	_cut = _to(_cut, 480.0 if game.hot else 1300.0 if held else 1800.0 if game.scan_on else 2600.0 if game.life < 1 else 9000.0, dt, .08)
	_filter.cutoff_hz = _cut

static func _to(v: float, target: float, dt: float, tau: float) -> float: return target + (v - target) * exp(-dt / tau)

func _layer(i: int, target: float, dt: float, tau: float) -> void:
	_gain[i] = _to(_gain[i], target, dt, tau)
	_mix.set_sync_stream_volume(i, linear_to_db(_gain[i]))
