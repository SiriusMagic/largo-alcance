shader_type spatial;
// Sombra de contacto del soldado sobre la tierra del fondo.
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec2 pie_i = vec2(-0.21, 0.0);
uniform vec2 pie_d = vec2(0.21, 0.0);
uniform float fuerza = 1.0;

float mancha(vec2 p, vec2 r) { return exp(-dot(p / r, p / r)); }

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.4, 2.0);
	float s = 0.85 * mancha(p - pie_i, vec2(0.10, 0.17)) + 0.85 * mancha(p - pie_d, vec2(0.10, 0.17));
	s += 0.42 * mancha(p - vec2(-0.05, -0.02), vec2(0.42, 0.26));
	s += 0.30 * mancha(p - vec2(-0.34, 0.16), vec2(0.60, 0.22));
	ALBEDO = vec3(0.012, 0.009, 0.006);
	ALPHA = clamp(s, 0.0, 0.88) * fuerza;
}
