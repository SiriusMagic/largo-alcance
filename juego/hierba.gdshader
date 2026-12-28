// Hierba seca: la punta (COLOR.r = 1) se inclina con el viento de verdad del valle.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform vec3 color : source_color = vec3(0.62, 0.56, 0.36);
uniform vec2 viento = vec2(0.0);
uniform float despeje = 0.0;  // con el ojo en la mira, la que está más cerca que esto no estorba

void vertex() {
	float fuerza = length(viento);
	float onda = sin(TIME * (1.6 + fuerza * 0.55) + VERTEX.x * 0.7 + VERTEX.z * 0.5) * 0.35 + 0.8;
	VERTEX.xz += viento * COLOR.r * 0.045 * onda;
	VERTEX.y -= COLOR.r * fuerza * 0.012 * onda;
	if (distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD) < despeje) {
		VERTEX = MODEL_MATRIX[3].xyz;
	}
}

void fragment() {
	ALBEDO = mix(vec3(0.30, 0.34, 0.16), color, 0.35 + 0.65 * COLOR.r) * (0.72 + 0.38 * COLOR.r);
	ROUGHNESS = 0.8;
}
