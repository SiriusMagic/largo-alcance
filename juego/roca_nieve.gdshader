// Piedra gris con nieve en las caras que miran al cielo.
shader_type spatial;
render_mode world_vertex_coords, diffuse_lambert_wrap;

uniform sampler2D grano : repeat_enable, filter_linear_mipmap;
uniform float mojado = 0.0;
varying vec3 mundo;
varying vec3 cara;

void vertex() {
	mundo = VERTEX;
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
	vec3 piedra = mix(vec3(0.17, 0.18, 0.20), vec3(0.36, 0.36, 0.38), g);
	float arriba = smoothstep(0.42, 0.62, cara.y + (m - 0.5) * 0.5);
	ALBEDO = mix(piedra, vec3(0.78, 0.82, 0.88) * (0.88 + 0.2 * g), arriba);
	ROUGHNESS = 0.92;
	SPECULAR = 0.08;
}
