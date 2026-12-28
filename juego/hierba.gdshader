// Hierba seca: la punta (COLOR.r = 1) se inclina con el viento de verdad del valle.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform vec3 color : source_color = vec3(0.62, 0.56, 0.36);
uniform vec2 viento = vec2(0.0);

void vertex() {
	float fuerza = length(viento);
	float onda = sin(TIME * (1.6 + fuerza * 0.55) + VERTEX.x * 0.7 + VERTEX.z * 0.5) * 0.35 + 0.8;
	VERTEX.xz += viento * COLOR.r * 0.045 * onda;
	VERTEX.y -= COLOR.r * fuerza * 0.012 * onda;
}

void fragment() {
	ALBEDO = color * (0.72 + 0.38 * COLOR.r);
	ROUGHNESS = 0.8;
}
