// Piedra de la selva: musgo en las caras que miran al cielo, y oscura y con brillo cerca del agua.
shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert_wrap;

uniform sampler2D grano : repeat_enable, filter_linear_mipmap;
uniform float agua = -1.0;
uniform float mojado = 0.0;
varying vec3 mundo;
varying vec3 cara;

void vertex() {
	mundo = VERTEX;
	// Las piedras van estiradas: la normal se corrige con el largo de cada eje
	vec3 x = MODEL_MATRIX[0].xyz;
	vec3 y = MODEL_MATRIX[1].xyz;
	vec3 z = MODEL_MATRIX[2].xyz;
	vec3 l = vec3(dot(x, x), dot(y, y), dot(z, z));
	cara = normalize(x * (dot(NORMAL, x) / (l.x * l.x)) + y * (dot(NORMAL, y) / (l.y * l.y)) + z * (dot(NORMAL, z) / (l.z * l.z)));
	NORMAL = cara;
}

void fragment() {
	float g = texture(grano, mundo.xz * 0.31 + mundo.y * vec2(0.23, 0.17)).r;
	float m = texture(grano, mundo.zx * 0.11).r;
	vec3 piedra = mix(vec3(0.17, 0.155, 0.125), vec3(0.36, 0.335, 0.28), g);
	vec3 musgo = mix(vec3(0.085, 0.15, 0.035), vec3(0.20, 0.30, 0.075), g);
	float arriba = smoothstep(0.55, 0.85, cara.y + (m - 0.5) * 0.45);
	float bajo = smoothstep(agua + 1.5, agua + 0.35, mundo.y + (g - 0.5) * 0.5);
	float humeda = max(bajo, mojado * 0.6);
	ALBEDO = mix(piedra, musgo, arriba * (1.0 - bajo * 0.85)) * (1.0 - 0.45 * humeda);
	ROUGHNESS = mix(0.95, 0.55, humeda);
	SPECULAR = 0.08 + 0.20 * humeda;
}
