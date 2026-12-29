shader_type canvas_item;
render_mode unshaded, blend_disabled;
// La grande carte : le même dessin, vu par une caméra qui se déplace, avec plusieurs lumières.
#define WORLD
#include "res://shaders/scene.gdshaderinc"
