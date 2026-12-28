// Ramas y hojas: color por vértice, y las hojas tiemblan con el viento.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform vec2 viento = vec2(0.0);

void vertex() {
	float fuerza = length(viento);
	float onda = sin(TIME * (2.0 + fuerza * 0.4) + VERTEX.x * 2.3 + VERTEX.z * 1.7 + VERTEX.y);
	VERTEX.xz += viento * UV.y * (0.006 + 0.004 * onda);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.7;
}
