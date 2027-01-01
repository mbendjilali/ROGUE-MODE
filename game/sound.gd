extends Node
## Musique et bruitages. La musique suit la partie : figée, il ne reste presque que la basse ; en marche, le rythme.

const STEMS := ["bass", "arp", "lead", "hat"]
## Cinq ambiances de même tempo et de même longueur, jouées ensemble : le fondu de l'une à l'autre ne se remarque pas.
## Le thème, la nuit (tools/night_music.gd), la forêt (tools/forest_music.gd), le bureau docile (tools/desk_music.gd),
## le menu et l'installation (tools/setup_music.gd).
const MOODS := ["", "night/", "forest/", "desk/", "setup/"]
const FIGHT_STEMS := ["bass", "arp", "lead", "hat", "dread"]      # écrites par tools/fight_music.gd
const PULSE := 8 * 5906.0 / 44100        # le cœur : deux coups toutes les deux noires, comme la grosse caisse
const SILENT := -80.0
const LEAD_AFTER := 10.0                 # la mélodie attend quatre mesures

var volume := .7: set = set_volume
var _music := AudioStreamPlayer.new()
var _mix := AudioStreamSynchronized.new()
var _gain := [1.0, 1.0, .0001, 1.0]
var _mood := [0.0, 0.0, 0.0, 0.0, 0.0]        # part de chaque ambiance
var _war := AudioStreamPlayer.new()      # la musique de combat, à part : les deux se fondent l'une dans l'autre
var _war_mix := AudioStreamSynchronized.new()
var _war_gain := [.0001, .0001, .0001, .0001, .0001]
var _was_super := false
var _fade := 0.0                         # 0 : calme, 1 : combat
var _filter := AudioEffectLowPassFilter.new()
var _cut := 9000.0
var _hush := 0.0                         # après une victoire, la musique reste étouffée un instant
var _shock := 0.0
var _inviting := false                   # la musique du menu a commencé
var _played := 0.0
var _players := {}
var _rub := AudioStreamPlayer.new()
var _rub_gain := 0.0
var _rub_target := 0.0
var _voices: Array[AudioStreamPlayer] = []      # le public du colisée : huit voix à la fois, jamais une boucle
var _mob := {}                           # ce qu'ils savent crier (Synth.mob)
var _turn := 0
var _said: AudioStreamWAV                # le dernier cri
const REPLY := .28                       # la foule réagit après le coup, jamais avec lui
const ACROSS := .14                      # et le gradin d'en face un peu après
var _shout := 1.0                        # temps avant la prochaine phrase
var _late := 0.0                         # temps avant sa réaction, et laquelle
var _glee := 0
var _talk: AudioStreamPlayer             # la phrase en cours, qu'une attaque fait taire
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
	for side in 2:                       # les deux gradins du colisée
		AudioServer.add_bus(); var k := AudioServer.bus_count - 1; var pan := AudioEffectPanner.new(); pan.pan = [-.75, .75][side]
		AudioServer.set_bus_name(k, ["Left", "Right"][side]); AudioServer.set_bus_send(k, &"Effects"); AudioServer.add_bus_effect(k, pan)
	set_volume(volume)
	_mix.stream_count = MOODS.size() * 4
	for m in MOODS.size():
		for i in 4: _mix.set_sync_stream(m * 4 + i, load("res://music/%s%s.wav" % [MOODS[m], STEMS[i]])); _mix.set_sync_stream_volume(m * 4 + i, SILENT)      # sinon toutes les musiques s'entendent, le temps d'une image
	_music.stream = _mix
	_music.bus = &"Music"
	add_child(_music)
	_war_mix.stream_count = 5
	for i in 5: _war_mix.set_sync_stream(i, load("res://music/fight/%s.wav" % FIGHT_STEMS[i])); _war_mix.set_sync_stream_volume(i, SILENT)
	_war.stream = _war_mix
	_war.bus = &"Music"
	add_child(_war)
	for i in 8: _voices.append(AudioStreamPlayer.new()); _voices[i].bus = [&"Left", &"Right"][i % 2]; add_child(_voices[i])
	_rub.bus = &"Effects"; _rub.volume_linear = 0; add_child(_rub)
	_making = WorkerThreadPool.add_task(func() -> void: _install.call_deferred(Synth.all(), Synth.rub(), Synth.mob()))
	_music.play()

func _exit_tree() -> void:               # ne pas quitter pendant la fabrication des bruitages
	if _making >= 0: WorkerThreadPool.wait_for_task_completion(_making); _making = -1

func _install(all: Dictionary, rub_: AudioStreamWAV, mob_: Dictionary) -> void:
	for n: StringName in all:
		_players[n] = []
		for s: AudioStreamWAV in all[n]:
			var p := AudioStreamPlayer.new()
			p.stream = s; p.bus = &"Effects"; p.max_polyphony = 3
			add_child(p)
			_players[n].append(p)
	if _making >= 0: WorkerThreadPool.wait_for_task_completion(_making); _making = -1
	_rub.stream = rub_; _rub.play()
	_mob = mob_;

func set_volume(v: float) -> void:
	volume = v
	if AudioServer.get_bus_index("Music") < 0: return
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Music"), .6 * v)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Effects"), 1.3 * v)

func play(n: StringName) -> void:
	if _players.has(n): _players[n].pick_random().play()
	if n == &"shock": _shock = 1.6; _cut = 400      # la musique se tait, puis celle de ROGUE prend sa place
	if n == &"passage" or n == &"swallow": _hush = .35 if n == &"passage" else 1.25; _cut = 3500; _rub_gain = 0; _rub_target = 0

func enter_fight() -> void:
	_war_gain.fill(.0001)
	_war.play()

## La foule : de petits robots, dans les gradins de gauche et de droite. Pour qu'on ne la prenne pas pour le Gatekeeper, elle parle
## toujours à plusieurs, réagit un temps après le coup, un gradin puis l'autre, et retient son souffle dès qu'il prépare une attaque.
func _crowd(f: Fight, dt: float) -> void:
	if _mob.is_empty(): return
	var b := f.boss(); var start := f.trap_long - f.trap if f.trap > 0 else 9.0
	if f.won or b == null or start < .9: f.roar = 0; _late = 0; return
	if f.roar: _glee = f.roar; _late = REPLY + ACROSS; f.roar = 0
	if _late > 0:
		var was := _late; _late -= dt
		for t: float in [ACROSS, 0.0]: if was > t and _late <= t: _cry("roar" if _glee > 0 else "groan", .95, randf_range(.95, 1.05))
		_shout = randf_range(1.4, 2.6); return
	if b.state not in [Fight.STALK, Fight.REST, Fight.STUNNED]:      # il se réveille ou il attaque
		_shout = maxf(_shout, .35)
		if _talk: _talk.volume_linear = move_toward(_talk.volume_linear, 0, dt * 6)
		return
	_shout -= dt
	if _shout > 0: return
	_shout = randf_range(1.6, 3.4) / (1 + f.cheer)
	_talk = _cry("boo" if b.frozen() else "yay" if f.ink < f.full * .55 else "tease", randf_range(.6, 1), randf_range(.9, 1.12))

## Un gradin puis l'autre, et jamais deux fois de suite la même phrase.
func _cry(what: String, loud: float, pitch := 1.0) -> AudioStreamPlayer:
	var all: Array = _mob[what]; var one: AudioStreamWAV = all.pick_random()
	if one == _said: one = all[(all.find(one) + 1) % all.size()]
	_said = one; _turn = (_turn + 1) % _voices.size()
	var p := _voices[_turn]
	p.stream = one; p.pitch_scale = pitch; p.volume_linear = loud; p.play()
	if p == _talk: _talk = null
	return p

func enter_world() -> void: _war_gain.fill(.0001); _played = 0

## Avant le bureau. Écran éteint, démarrage, générique : seulement les bruits de la machine. Puis le menu a sa musique, qui part
## de son début ; l'installation y ajoute la mélodie, et le bureau la reprend sans coupure.
func follow_startup(state: int, dt: float) -> void:
	_blend(0, dt); _rub_gain = 0; _rub_target = 0; _rub.volume_linear = 0; _hush = 0
	var on := state in [Startup.MENU, Startup.SETUP]
	if on and not _inviting: _music.play(); _mood.fill(0.0); _mood[4] = 1.0; _gain.fill(.0001)
	_inviting = on
	for i in 4: _layer(i, [1.0, .9, .8 if state == Startup.SETUP else .0001, .8][i] if on else .0001, dt, .8 if on else .25)
	_cut = _to(_cut, 9000.0, dt, .3); _filter.cutoff_hz = _cut

func rub(speed: float) -> void: _rub_target = minf(.09, speed * .006)

## Hors combat : l'ambiance du lieu, et le bourdon du combat, qui monte quand le danger approche.
func follow_world(w: World, dt: float) -> void:
	var near := w.threat()
	if not _war.playing: _war.play()
	var war := w is Desktop and near > 2      # il attaque : toute sa musique, sauf la mélodie, qui vient avec la fuite
	_shock = maxf(0, _shock - dt)
	if _shock > 0: _blend(0, dt); _music.volume_linear = 0
	else: _blend(1.0 if war else .42 * near, dt * (3 if war else 1))
	for i in 5:
		var to: float = [.9, .6, .8 if war and w.phase in [Desktop.FLEE, Desktop.BEHIND, Desktop.CHASE] else .0001, .7, .6][i] if war else [.0001, .0001, .0001, .0001, .95][i]
		_war_gain[i] = _to(_war_gain[i], to, dt, .4)
		_war_mix.set_sync_stream_volume(i, linear_to_db(_war_gain[i]))
	_played += dt
	_rub_gain = _to(_rub_gain, _rub_target, dt, .03); _rub_target = _to(_rub_target, 0, dt, .05)
	_rub.volume_linear = _rub_gain
	if _hush > 0:
		_hush -= dt; _cut = maxf(110, _cut * pow(110.0 / 3500, dt / .35)); _filter.cutoff_hz = _cut
		return
	_go(w.mood(), dt / 1.8)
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
	if _fade == 0 and was > 0: _war.stop()      # à la fin du fondu seulement : un combat peut commencer au milieu d'une image

## Où en est le battement, en secondes. La lampe bat avec la musique.
func heartbeat() -> float: return fmod(_war.get_playback_position() + AudioServer.get_time_since_last_mix(), PULSE)

## Combat : la mélodie se tait entre les vagues, le bourdon monte de vague en vague et quand un super-sbire est là.
## La lumière étouffe le son.
func follow_fight(f: Fight, dt: float) -> void:
	if f.sealed: _crowd(f, dt)
	if f.dusk > 0:                       # le combat est gagné : la musique de nuit revient
		_go(1, 1); _blend(0, dt)
		for i in 4: _layer(i, [1.0, .55, .8, .35][i], dt, .4)
		_cut = _to(_cut, 9000.0, dt, .3); _filter.cutoff_hz = _cut
		return
	_blend(1, dt)
	_rub_gain = 0; _rub.volume_linear = 0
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

static func _to(v: float, target: float, dt: float, tau: float) -> float: return target + (v - target) * exp(-dt / tau)

## Vers une ambiance : k, sa place dans MOODS.
func _go(k: int, step: float) -> void:
	for m in _mood.size(): _mood[m] = move_toward(_mood[m], 1.0 if m == k else 0.0, step)

func _layer(i: int, target: float, dt: float, tau: float) -> void:
	_gain[i] = _to(_gain[i], target, dt, tau)
	for m in _mood.size(): _mix.set_sync_stream_volume(m * 4 + i, linear_to_db(maxf(.0001, _gain[i] * sin(_mood[m] * PI / 2))))
