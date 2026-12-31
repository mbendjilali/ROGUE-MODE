extends SceneTree
## La planche de ROGUE paroxysmique : la seule image de lui avant l'affrontement final. Rien ici n'est chargé par le jeu.
## Il y est montré comme il apparaîtra : mêmes points, même trame, même verre que le jeu, et la vraie MODE 4 devant lui.
## godot --path game --audio-driver Dummy --windowed --position 9000,9000 -s "$PWD/tools/paroxysme/planche.gd" -- <image à écrire>
const MONO := preload("res://fonts/VT323.woff2")
## Nom, ouverture, silhouette, tourné, grossi, visé.
const SMALL := [["it opens", .35, 0.0, Vector2.ZERO, 1.35, Vector2.ZERO], ["from the side", 1.0, 0.0, Vector2(.85, .10), 1.0, Vector2.ZERO], ["the old eye is still in there", 1.0, 0.0, Vector2.ZERO, 2.6, Vector2(0, .02)], ["from far away", 1.0, 1.0, Vector2.ZERO, .8, Vector2.ZERO]]

func _init() -> void:
	var big := _him(Vector2i(536, 302), 1, 0, Vector2(-.16, -.12), .92, Vector2(0, -.02)); var small := SMALL.map(func(q: Array) -> Texture2D: return _him(Vector2i(134, 75), q[1], q[2], q[3], q[4], q[5]))
	var game := SubViewport.new(); game.size = Vector2i(1600, 900); game.disable_3d = true; game.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(game)
	var her := PackedVector2Array(); for i in 7: her.append(Vector2(800 - i * 3, 806 + i * 2))
	_pass(game, load("res://depths/screen.gdshader"), Rect2(0, 0, 1600, 900), {relief = big, low = Vector2(536, 302), slip = Vector2.ZERO, body = her, look = Vector2(0, -1), time = 2.3})
	_pass(game, load("res://shaders/post.gdshader"), Rect2(0, 0, 1600, 900), {res = Vector2(1600, 900), power = 1.0, lamp = Vector2(-9000, -9000), gate_k = -1.0, time = 2.3, seed = 7.0})
	var v := SubViewport.new(); v.size = Vector2i(1610, 1166); v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	_show(v, game.get_texture(), Rect2(5, 0, 1600, 900))
	for i in 4: _show(v, small[i], Rect2(i * 403, 908, 402, 225)); _say(v, SMALL[i][0], Vector2(i * 403 + 8, 1134))
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); quit()

func _him(low: Vector2i, open: float, shape: float, look: Vector2, zoom: float, aim: Vector2) -> Texture2D:
	var last: Texture2D
	for name: String in ["rogue", "points"]:
		var v := SubViewport.new(); v.size = low; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; root.add_child(v)
		var s := Shader.new(); s.code = FileAccess.get_file_as_string((get_script() as Script).resource_path.get_base_dir() + "/%s.gdshader" % name)
		_pass(v, s, Rect2(Vector2.ZERO, low), {raw = last, open = open, shape = shape, size = Vector2(low), look = look, zoom = zoom, aim = aim, now = 2.3}); last = v.get_texture()
	return last

func _pass(v: Node, s: Shader, b: Rect2, q: Dictionary) -> void:
	var r := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = s; r.material = m; r.position = b.position; r.size = b.size; v.add_child(r)
	for k: String in q: m.set_shader_parameter(k, q[k])
func _show(v: Node, t: Texture2D, b: Rect2) -> void:
	var r := TextureRect.new(); r.texture = t; r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.position = b.position; r.size = b.size; v.add_child(r)
func _say(v: Node, text: String, at: Vector2) -> void:
	var l := Label.new(); l.text = text; l.position = at; l.add_theme_font_override("font", MONO); l.add_theme_font_size_override("font_size", 26); v.add_child(l)
