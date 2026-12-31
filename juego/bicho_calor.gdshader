// Lo mismo que calor.gdshader, con las patas en su sitio: la mira térmica los ve moverse.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://juego/bicho.gdshaderinc"

uniform float grado = 1.0;

void vertex() {
	VERTEX = mover_bicho(VERTEX, UV, UV2, INSTANCE_CUSTOM, TIME);
}

void fragment() {
	if ((CAMERA_VISIBLE_LAYERS & (1u << 18u)) == 0u) {
		discard;                       // el mundo de afuera del lente se ve a simple vista, sin calor
	}
	float h = grado * mix(0.52, 1.0, clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	ALBEDO = vec3(h, 0.0, h);
}
