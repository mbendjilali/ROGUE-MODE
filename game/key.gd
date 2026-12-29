class_name Key extends BaseButton
## Une touche en plastique du moniteur.

const FONT := preload("res://fonts/Michroma.woff2")
var label := ""
var latched := false:                    # reste enfoncée
	set(v): latched = v; queue_redraw()
var _part: ColorRect

func _init(text: String, width: float) -> void:
	label = text
	custom_minimum_size = Vector2(width, 44)
	size = custom_minimum_size
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_part = Facade.part(self, 0)

func _draw() -> void:
	var down := latched or get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	_part.material.set_shader_parameter("value", 1.0 if down else 0.0)
	var y := 4.0 if down else 0.0
	var w := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(FONT, Vector2((size.x - w) / 2, y + size.y / 2 + (FONT.get_ascent(14) - FONT.get_descent(14)) / 2), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#241d1a"))
	if has_focus(true): draw_rect(Rect2(-5, y - 5, size.x + 10, size.y + 10), Color("#ffd9b8"), false, 2)
