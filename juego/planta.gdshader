// Ramas y hojas: color por vértice, y las hojas se mueven con las mismas ráfagas que el pasto.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform vec2 viento = vec2(0.0);
uniform float despeje = 0.0;  // con el ojo en la mira, los arbustos más cercanos no estorban; los árboles sí
uniform float hasta = 0.0;    // más lejos que esto la reemplaza su foto (tarjeta.gdshader). 0: nunca

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	float fuerza = length(viento);
	vec2 rumbo = viento / max(fuerza, 0.01);
	float racha = sin(TIME * 1.4 - dot(raiz.xz, rumbo) * 0.35);
	float tiembla = sin(TIME * 3.7 + VERTEX.x * 2.3 + VERTEX.z * 1.7 + VERTEX.y);
	VERTEX.xz += viento * UV.y * (0.006 + 0.005 * racha + 0.003 * tiembla);
	float d = distance(raiz, CAMERA_POSITION_WORLD);
	if ((hasta > 0.0 && d >= hasta) || (d < despeje && PROJECTION_MATRIX[1][1] > 6.0 && length(MODEL_MATRIX[1].xyz) < 2.0)) {
		VERTEX = raiz;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.7;
}
