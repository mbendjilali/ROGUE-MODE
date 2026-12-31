extends SceneTree
## La planche de ROGUE paroxysmique : la seule image de lui avant l'affrontement final. Rien ici n'est chargé par le jeu.
## godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/paroxysme/planche.gd" -- <image à écrire>
const MONO := preload("res://fonts/VT323.woff2")
const SMALL := [["the eye", 0.0, 0.0], ["it tears", .38, 0.0], ["it opens", .70, 0.0], ["from far away", 1.0, 1.0]]

func _init() -> void:
	var v := SubViewport.new(); v.size = Vector2i(1600, 1160); v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	var s := Shader.new(); s.code = FileAccess.get_file_as_string((get_script() as Script).resource_path.get_base_dir() + "/rogue.gdshader")
	_view(v, s, Rect2(0, 0, 1600, 900), 1, 0, 3)
	for i in 4: _view(v, s, Rect2(i * 400, 908, 396, 223), SMALL[i][1], SMALL[i][2], 9); _say(v, SMALL[i][0], Vector2(i * 400 + 8, 1130))
	var she := ColorRect.new(); she.color = Color("#5aa8ff"); she.size = Vector2(42, 42); she.position = Vector2(1180, 830); v.add_child(she); _say(v, "MODE 4, same scale", Vector2(1232, 836))
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); quit()

func _view(v: Node, s: Shader, b: Rect2, open: float, shape: float, pt: float) -> void:
	var r := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = s; r.material = m; r.position = b.position; r.size = b.size; v.add_child(r)
	for q: Array in [["open", open], ["shape", shape], ["pt", pt], ["now", 2.3]]: m.set_shader_parameter(q[0], q[1])
func _say(v: Node, text: String, at: Vector2) -> void:
	var l := Label.new(); l.text = text; l.position = at; l.add_theme_font_override("font", MONO); l.add_theme_font_size_override("font_size", 26); v.add_child(l)
