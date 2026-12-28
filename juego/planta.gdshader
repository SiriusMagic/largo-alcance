// Ramas y hojas: color por vértice, y las hojas tiemblan con el viento.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform vec2 viento = vec2(0.0);
uniform float despeje = 0.0;  // con el ojo en la mira, los arbustos más cercanos no estorban; los árboles sí

void vertex() {
	float fuerza = length(viento);
	float onda = sin(TIME * (2.0 + fuerza * 0.4) + VERTEX.x * 2.3 + VERTEX.z * 1.7 + VERTEX.y);
	VERTEX.xz += viento * UV.y * (0.006 + 0.004 * onda);
	if (length(MODEL_MATRIX[1].xyz) < 2.0 && distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD) < despeje) {
		VERTEX = MODEL_MATRIX[3].xyz;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.7;
}
