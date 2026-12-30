extends SceneTree
## Exporte la bande originale : godot --headless --path game -s "$PWD/tools/soundtrack.gd" -- <dossier absolu>
##
## Mélange les pistes du jeu avec les volumes de sound.gd. Les instruments entrent l'un après l'autre, le thème passe
## plusieurs fois, puis tout s'éteint. Un fichier WAV stéréo par morceau.

const RATE := 44100
const BAR := 110250                      # une mesure à 96 à la noire
const WAR := 94496                       # une mesure de la musique de combat, à 112
## Un morceau : durée en mesures, fondu final en mesures, puis ses pistes : fichier, [mesure, volume, mesure, volume…].
const TRACKS := {
	"01 - The Desktop": [BAR, 56, 8, {
		"bass": [0, 0, 1, 1.0], "arp": [2, 0, 6, .65, 32, .75, 40, 1.0], "hat": [7.9, 0, 8, .6, 16, 1.0], "lead": [15.9, 0, 16, .9, 32, 1.0]}],
	"02 - The Lamp Is Asleep": [BAR, 56, 8, {
		"night/bass": [0, 0, 3, 1.0], "night/arp": [3, 0, 8, .9], "night/hat": [11.9, 0, 12, 1.0], "night/lead": [15.9, 0, 16, 1.0]}],
	"03 - The Forest": [BAR, 72, 8, {
		"forest/arp": [0, .8, 8, 1.0, 40, 1.0, 44, .7, 48, 1.0], "forest/bass": [3, 0, 8, 1.0], "forest/hat": [15.9, 0, 16, .9, 47.9, .9, 48, 1.15], "forest/lead": [15.9, 0, 16, 1.0, 32, 1.0, 33, 0, 47, 0, 48, 1.1]}],
	"04 - Sentinels": [WAR, 72, 6, {
		"fight/dread": [0, 0, 2, .45, 32, .55, 64, .75], "fight/bass": [3.9, 0, 4, .50], "fight/hat": [7.9, 0, 8, .42, 48, .54], "fight/arp": [11.9, 0, 12, .55, 48, .85], "fight/lead": [15.9, 0, 16, .40, 48, .48]}],
	"05 - Wallpapers": [BAR, 80, 8, {       # une seule marche, du bureau à la forêt : dans le jeu aussi, les trois versions avancent ensemble
		"bass": [0, 1.0, 15, 1.0, 17, 0], "arp": [0, .55, 15, .8, 17, 0], "hat": [3.9, 0, 4, .8, 15, 1, 17, 0], "lead": [3.9, 0, 4, .8, 15, 1, 17, 0],
		"night/bass": [15, 0, 17, 1.0, 31, 1.0, 34, 0], "night/arp": [15, 0, 17, .9, 31, .9, 34, 0], "night/hat": [15, 0, 17, 1.0, 31, 1, 34, 0], "night/lead": [15, 0, 17, 1.0, 31, 1, 34, 0],
		"forest/bass": [31, 0, 34, 1.0], "forest/arp": [31, 0, 34, 1.0], "forest/hat": [39.9, 0, 40, .9, 63.9, .9, 64, 1.15], "forest/lead": [31, 0, 34, .9, 64, 1.1]}],
	"06 - She Never Says No": [BAR, 48, 8, {       # le bureau du début ; aux huit dernières mesures, les mêmes notes repassent en mineur
		"desk/hat": [0, 1.0, 31, 1.0, 33, 0], "desk/arp": [1.9, 0, 2, .9, 31, .9, 33, 0], "desk/bass": [3.9, 0, 4, 1.0, 31, 1.0, 33, 0], "desk/lead": [7.9, 0, 8, 1.0, 31, 1.0, 33, 0],
		"bass": [31, 0, 33, 1.0], "arp": [31, 0, 33, .75], "hat": [31, 0, 33, .9], "lead": [31, 0, 33, 1.0]}]}
var _stems := {}
var _dir := ""

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty(): print("il manque le dossier"); quit(1); return
	_dir = a[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	for name: String in TRACKS: for k: String in TRACKS[name][3]: if not _stems.has(k): _stems[k] = _read("res://music/%s.wav" % k)
	var group := WorkerThreadPool.add_group_task(func(i: int) -> void: _mix(TRACKS.keys()[i]), TRACKS.size())
	WorkerThreadPool.wait_for_group_task_completion(group)
	quit()

## Le fichier d'origine, pas la version compressée du jeu. Rend [voies, échantillons].
static func _read(path: String) -> Array:
	var s := AudioStreamWAV.load_from_file(path, {"compress/mode": 0})
	return [2 if s.stereo else 1, s.data]

static func _gain(points: Array, bar: float) -> float:
	if bar <= points[0]: return points[1]
	for i in range(2, points.size(), 2):
		if bar < points[i]: return lerpf(points[i - 1], points[i + 1], (bar - points[i - 2]) / (points[i] - points[i - 2]))
	return points[-1]

func _mix(name: String) -> void:
	var t: Array = TRACKS[name]
	var n: int = t[0] * t[1]
	var l := PackedFloat32Array(); l.resize(n)
	var r := PackedFloat32Array(); r.resize(n)
	for k: String in t[3]:
		var wide: int = _stems[k][0]
		var d: PackedByteArray = _stems[k][1]
		@warning_ignore("integer_division")
		var size := d.size() / 2 / wide
		var g := 0.0
		for i in n:
			if i % 256 == 0: g = _gain(t[3][k], float(i) / t[0]) / 32768
			if g == 0: continue
			var p := i % size * wide * 2
			l[i] += d.decode_s16(p) * g
			r[i] += d.decode_s16(p + (2 if wide == 2 else 0)) * g
	var peak := 0.0; var power := 0.0
	for i in n: peak = maxf(peak, maxf(absf(l[i]), absf(r[i]))); power += l[i] * l[i] + r[i] * r[i]
	var k := .150 / sqrt(power / n / 2)                            # tous les morceaux à la même force ; les crêtes s'arrondissent
	var out := PackedByteArray(); out.resize(n * 4)
	var fade: int = t[0] * t[2]
	for i in n:
		var e := k * (1.0 if i < n - fade else pow(float(n - i) / fade, 1.6)) * minf(1, i / 400.0)
		out.encode_s16(i * 4, int(32767 * .92 * tanh(l[i] * e / .92)))
		out.encode_s16(i * 4 + 2, int(32767 * .92 * tanh(r[i] * e / .92)))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = RATE; s.stereo = true; s.data = out
	s.save_to_wav(_dir.path_join(name + ".wav"))
	print("%-26s %d:%02d   crete %.2f avant l'arrondi" % [name, n / RATE / 60, n / RATE % 60, peak * k])
