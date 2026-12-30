// Una bota marcada en la nieve: suela y taco, azul por dentro y con un borde claro.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float luz = 1.0;

void vertex() {
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.9965, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float suela = length((p - vec2(0.0, -0.28)) / vec2(0.62, 0.62));
	float taco = length((p - vec2(0.0, 0.62)) / vec2(0.48, 0.30));
	float d = min(suela, taco);
	float hondo = smoothstep(1.0, 0.72, d);
	float borde = smoothstep(1.28, 1.02, d) * (1.0 - hondo);
	ALBEDO = mix(vec3(0.90, 0.94, 1.0), vec3(0.34, 0.42, 0.56), hondo) * luz;
	ALPHA = hondo * 0.62 + borde * 0.30;
}
