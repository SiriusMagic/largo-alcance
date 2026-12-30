// Animales de cuatro patas: un color por vértice y las patas movidas aquí mismo.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
#include "res://juego/bicho.gdshaderinc"

void vertex() {
	VERTEX = mover_bicho(VERTEX, UV, UV2, INSTANCE_CUSTOM, TIME);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
}
