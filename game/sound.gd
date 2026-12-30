extends Node
## Musique et bruitages. La musique suit la partie : figée, il ne reste presque que la basse ; en marche, le rythme ;
## près de la sortie, la mélodie.

const STEMS := ["bass", "arp", "lead", "hat"]
const NIGHT_STEMS := ["bass", "arp", "lead", "hat"]               # écrites par tools/night_music.gd, calées sur celles du jour
const FIGHT_STEMS := ["bass", "arp", "lead", "hat", "dread"]      # écrites par tools/fight_music.gd
const PULSE := 8 * 5906.0 / 44100        # le cœur : deux coups toutes les deux noires, comme la grosse caisse
const LEAD_AFTER := 10.0                 # la mélodie attend quatre mesures

var volume := .7: set = set_volume
var _music := AudioStreamPlayer.new()
var _mix := AudioStreamSynchronized.new()
var _gain := [1.0, 1.0, .0001, 1.0]
var _moon := 0.0                         # 0 : jour, 1 : nuit
var _wood := 0.0                         # 0 : bureau, 1 : forêt
var _war := AudioStreamPlayer.new()      # la musique de combat, à part : les deux se fondent l'une dans l'autre
var _war_mix := AudioStreamSynchronized.new()
var _war_gain := [.0001, .0001, .0001, .0001, .0001]
var _was_super := false
var _fade := 0.0                         # 0 : puzzle, 1 : combat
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
	var limit := AudioEffectHardLimiter.new()                      # quand tout sonne à la fois, rien ne sature
	limit.ceiling_db = -.5
	AudioServer.add_bus_effect(0, limit)
	_filter.cutoff_hz = _cut
	_filter.resonance = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), _filter)
	set_volume(volume)
	_mix.stream_count = 12               # jour, nuit, forêt : tout avance ensemble, le fondu ne se remarque pas
	for i in 4:
		_mix.set_sync_stream(i, load("res://music/%s.wav" % STEMS[i]))
		_mix.set_sync_stream(i + 4, load("res://music/night/%s.wav" % NIGHT_STEMS[i]))
		_mix.set_sync_stream(i + 8, load("res://music/forest/%s.wav" % STEMS[i]))      # écrites par tools/forest_music.gd
	_music.stream = _mix
	_music.bus = &"Music"
	add_child(_music)
	_war_mix.stream_count = 5
	for i in 5: _war_mix.set_sync_stream(i, load("res://music/fight/%s.wav" % FIGHT_STEMS[i]))
	_war.stream = _war_mix
	_war.bus = &"Music"
	add_child(_war)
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
	if n == &"passage": _hush = .35; _cut = 3500; _rub_gain = 0; _rub_target = 0; _hum_gain = 0
	if n == &"swallow": _hush = 1.25; _cut = 3500; _rub_gain = 0; _rub_target = 0; _hum_gain = 0

## Un geste de la souris sur l'objet tenu.
func dragged(game: Game, speed: float) -> void:
	if game.held == Game.LAMP: _hum.pitch_scale = (82 + 138 * (1 - game.s.lamp_y / Logic.H) + 40 * game.s.lamp_x / Logic.W) / 110
	else: _rub_target = minf(.09, speed * .006)

func enter_fight() -> void:
	_war_gain.fill(.0001)
	_war.play()

func leave_fight() -> void: _played = LEAD_AFTER

func enter_world() -> void: _war_gain.fill(.0001); _played = 0

func rub(speed: float) -> void: _rub_target = minf(.09, speed * .006)

## La grande carte : la forêt ; la nuit dans un puzzle ; et le bourdon du combat, qui monte quand l'œil de ROGUE approche.
func follow_world(w: World, dt: float) -> void:
	var near := w.threat()
	if not _war.playing: _war.play()
	_blend(.42 * near, dt)
	for i in 5:
		_war_gain[i] = _to(_war_gain[i], [.0001, .0001, .0001, .0001, .95][i], dt, .4)
		_war_mix.set_sync_stream_volume(i, linear_to_db(_war_gain[i]))
	_played += dt
	_rub_gain = _to(_rub_gain, _rub_target, dt, .03); _rub_target = _to(_rub_target, 0, dt, .05)
	_rub.volume_linear = _rub_gain; _hum.volume_linear = 0
	if _hush > 0:
		_hush -= dt; _cut = maxf(110, _cut * pow(110.0 / 3500, dt / .35)); _filter.cutoff_hz = _cut
		return
	_wood = move_toward(_wood, 1, dt / 1.5)
	_moon = move_toward(_moon, 1.0 if w.here().knot else 0.0, dt / 1.8)
	var held := w.dragging
	_layer(0, .75 if held else 1.0, dt, .25)
	_layer(1, .18 if held else .70, dt, .25)
	_layer(2, .0001 if held or _played < LEAD_AFTER else .75 * (1 - .7 * near), dt, .5)
	_layer(3, .0001 if held else 1.0 if w.v.length() > 40 else .3, dt, .10)
	_cut = _to(_cut, 480.0 if w.hot else 1300.0 if held else 2200.0 if w.seen > 0 else 9000.0, dt, .10)
	_filter.cutoff_hz = _cut

func _blend(target: float, dt: float) -> void:
	var was := _fade
	_fade = move_toward(_fade, target, dt / .5)
	_music.volume_linear = cos(_fade * PI / 2)
	_war.volume_linear = sin(_fade * PI / 2)
	if _fade == 0 and was > 0: _war.stop()      # à la fin du fondu seulement : un combat peut commencer au milieu d'une image du puzzle

## Où en est le battement, en secondes. La lampe bat avec la musique.
func heartbeat() -> float: return fmod(_war.get_playback_position() + AudioServer.get_time_since_last_mix(), PULSE)

## Combat : la mélodie se tait entre les vagues, le bourdon monte de vague en vague et quand un super-sbire est là.
## La lumière étouffe le son.
func follow_fight(f: Fight, dt: float) -> void:
	if f.dusk > 0:                       # le combat est gagné : la musique de nuit revient
		_moon = 1; _blend(0, dt)
		for i in 4: _layer(i, [1.0, .55, .8, .35][i], dt, .4)
		_cut = _to(_cut, 9000.0, dt, .3); _filter.cutoff_hz = _cut
		return
	_blend(1, dt)
	_rub_gain = 0; _rub.volume_linear = 0; _hum_gain = 0; _hum.volume_linear = 0
	var calm := f.won or f.dead > 0
	var threat := 1.0 if f.sealed else .6 if f.hunting else float(f.wave) / (f.waves.size() - 1)
	var big := f.foes.any(func(o: Fight.Foe) -> bool: return o.big)
	var goal := [.50, .55 + .3 * threat, .40, .42 + .12 * threat, .40 + .25 * threat + (.25 if big else 0.0)]
	if f.pause > 0: goal[2] = .0001; goal[1] = .25
	if calm: goal = [.0001 if f.won else .3, .0001, .0001, .0001, .55]
	var quick := .25
	if f.rampage > 0:                    # le super-combo prend toute la place, puis la musique revient d'un coup
		goal = [.0001, .0001, .0001, .0001, .10]; quick = .04
	elif _was_super: quick = .03
	_was_super = f.rampage > 0 or f.boom > 0
	for i in 5:
		_war_gain[i] = _to(_war_gain[i], goal[i], dt, quick)
		_war_mix.set_sync_stream_volume(i, linear_to_db(_war_gain[i]))
	_cut = _to(_cut, 420.0 if f.dead > 0 else 1500.0 if f.light > .3 else 9000.0, dt, .08)
	_filter.cutoff_hz = _cut

func follow(game: Game, dt: float) -> void:
	_blend(0, dt)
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
	_moon = move_toward(_moon, 1.0 if game.s.night else 0.0, dt / .6)
	_wood = move_toward(_wood, 1.0 if game.is_place(game.level) else 0.0, dt / 1.5)
	var held := game.dragging
	var out := (game.door if game.door else game.s.nearest(game.x, game.y)).box.get_center()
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
	_mix.set_sync_stream_volume(i, linear_to_db(maxf(.0001, _gain[i] * cos(_moon * PI / 2) * cos(_wood * PI / 2))))
	_mix.set_sync_stream_volume(i + 8, linear_to_db(maxf(.0001, _gain[i] * cos(_moon * PI / 2) * sin(_wood * PI / 2))))
	_mix.set_sync_stream_volume(i + 4, linear_to_db(maxf(.0001, _gain[i] * sin(_moon * PI / 2))))
