extends SceneTree
## La vraie forêt, et les étages du dessous, photographiés de très haut : la matière des tableaux de tableaux.gd.
## godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/traversee/survol.gd" -- <dossier absolu>
const UNIT := 4.0                          # unités de la carte par point

func _init() -> void: _go.call_deferred()

func _shot(v: SubViewport, file: String) -> Image:
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
	if file: im.save_png(file)
	return im

## Un œil droit au-dessus du milieu, assez haut pour que tout tienne ; il penche un peu, pour qu'on voie les falaises.
func _above(lens: Camera3D, box: Rect2, high: float) -> void:
	var c := box.get_center(); var e := c + Vector2(0, box.size.y * .55); var k := 20.0 / high
	lens.position = Vector3(e.x, -e.y, high); lens.set_frustum(box.size.y * k, Vector2(c.x - e.x, e.y - c.y) * k, 20, high + 3000)

func _go() -> void:
	var to := OS.get_cmdline_user_args()[0]
	var main: Control = load("res://main.tscn").instantiate(); main.records_path = ""; root.add_child(main)
	main.set_process(false); main.start_world()
	var w: World = main.world; var f: SubViewport = main.get_node("Forest"); var m: ShaderMaterial = f.paper
	w.time = 9; main.realm.follow(0, Vector2(800, 450), true); f.look(Vector2.ZERO)
	f.size = Vector2i(w.size / UNIT); _above(f.lens, Rect2(Vector2.ZERO, w.size), 11000)
	for k: Array in [["cam", Vector2.ZERO], ["nb", 0], ["np", 0], ["ns", 0], ["nt", 0], ["rise", 0.0], ["eye_x", w.size.x / 2], ["her_at", Vector2(-999, -999)], ["ambient", Vector3(.42, .50, .74)]]: m.set_shader_parameter(k[0], k[1])
	var all := PackedVector4Array(); all.resize(4); m.set_shader_parameter("hush", all)
	for pass_ in 2:
		var at := PackedVector4Array(); var what := PackedVector4Array(); var z := PackedFloat32Array()
		for l: World.Lamp in w.lamps.slice(pass_ * 10, pass_ * 10 + 10): at.append(Vector4(l.at.x, l.at.y, l.r * 1.15, 1.25)); what.append(Vector4(0, 10, 0, 0)); z.append(w.ground(l.at) + 170)
		m.set_shader_parameter("nl", at.size()); at.resize(10); what.resize(10); z.resize(10)
		for k: Array in [["light", at], ["light_is", what], ["light_z", z]]: m.set_shader_parameter(k[0], k[1])
		await _shot(f, to + "/foret%d.png" % pass_)
	main.queue_free(); await process_frame
	for name_: String in ["city", "mine", "leak", "home", "boot"]:
		var v: Control = load("res://depths/viewer.gd").new(); v.still = true; v.at = v.PLACES.find(name_); root.add_child(v)
		await process_frame; v.step(4.0); v.step(.05)
		var b: Rect2 = v.place.bounds; print(name_, " ", b, " eye ", v.place.eye)
		v._pix.size = Vector2i(b.size / 3); _above(v._eye, b, 5200)
		await _shot(v._pix, to + "/%s.png" % name_); v.queue_free(); await process_frame
	quit()
