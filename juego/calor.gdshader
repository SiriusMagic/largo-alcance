// Marca lo tibio para la mira térmica: magenta puro, que nada más en el mundo tiene. nocturna.gdshader lo vuelve blanco.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform float grado = 1.0;

void fragment() {
	if ((CAMERA_VISIBLE_LAYERS & (1u << 18u)) == 0u) {
		discard;                       // el mundo de afuera del lente se ve a simple vista, sin calor
	}
	float de_frente = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float h = grado * mix(0.52, 1.0, de_frente);
	ALBEDO = vec3(h, 0.0, h);
}
