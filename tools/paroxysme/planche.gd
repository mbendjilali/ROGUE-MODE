extends SceneTree
## La planche de ROGUE paroxysmique : la seule image de lui avant l'affrontement final. Rien ici n'est chargé par le jeu.
## godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/paroxysme/planche.gd" -- <image à écrire>
const MONO := preload("res://fonts/VT323.woff2")
## Nom, ouverture, silhouette, tourné, grossi, visé.
const SMALL := [["it opens", .35, 0.0, Vector2(.0, .0), 1.35, Vector2.ZERO], ["from the side", 1.0, 0.0, Vector2(.85, .10), 1.0, Vector2.ZERO], ["the old eye is still in there", 1.0, 0.0, Vector2(.0, .0), 3.4, Vector2(0, .02)], ["from far away", 1.0, 1.0, Vector2.ZERO, .8, Vector2.ZERO]]

func _init() -> void:
	var v := SubViewport.new(); v.size = Vector2i(1600, 1166); v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var s := Shader.new(); s.code = FileAccess.get_file_as_string((get_script() as Script).resource_path.get_base_dir() + "/rogue.gdshader")
	_view(v, s, Rect2(0, 0, 1600, 900), 1, 0, Vector2(-.16, -.12), 1, Vector2.ZERO)
	for i in 4: var q: Array = SMALL[i]; _view(v, s, Rect2(i * 401, 908, 397, 224), q[1], q[2], q[3], q[4], q[5]); _say(v, q[0], Vector2(i * 401 + 8, 1134))
	var her := Vector2(800, 838)            # MODE 4, à la même échelle
	for q: Array in [[21, Color("#3a55d8")], [17, Color("#2f8cff")], [12, Color("#0f1c58")]]: _dot(v, her, q[0], q[1])
	for x: float in [-6, 6]: _dot(v, her + Vector2(x, 0), 3, Color.WHITE)
	_say(v, "MODE 4, same scale", Vector2(832, 824)); root.add_child(v)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); quit()

func _view(v: Node, s: Shader, b: Rect2, open: float, shape: float, look: Vector2, zoom: float, aim: Vector2) -> void:
	var r := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = s; r.material = m; r.position = b.position; r.size = b.size; v.add_child(r)
	for q: Array in [["open", open], ["shape", shape], ["size", b.size], ["look", look], ["zoom", zoom], ["aim", aim], ["pt", 2.0 if b.size.x > 500 else 1.0], ["now", 2.3]]: m.set_shader_parameter(q[0], q[1])
func _dot(v: Node, at: Vector2, r: float, c: Color) -> void:
	var n := Polygon2D.new(); var l := PackedVector2Array()
	for i in 24: l.append(at + (Vector2.from_angle(i * TAU / 24) * r / 3).round() * 3)
	n.polygon = l; n.color = c; v.add_child(n)
func _say(v: Node, text: String, at: Vector2) -> void:
	var l := Label.new(); l.text = text; l.position = at; l.add_theme_font_override("font", MONO); l.add_theme_font_size_override("font_size", 26); v.add_child(l)
