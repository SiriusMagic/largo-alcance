// Suelo del valle: color por vértice, grano de arena y relieve fino, todo calculado.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform float mojado = 0.0;
uniform sampler2D grano : repeat_enable, filter_linear_mipmap;
varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = NORMAL;
}

float arena(vec2 p) {
	// Ondas que deja el viento: el grano estirado a lo ancho
	return 0.6 * texture(grano, p * vec2(0.07, 0.16)).r + 0.75 * texture(grano, p.yx * 0.42).r;
}

void fragment() {
	float fino = texture(grano, mundo.xz * 0.055).r;
	float ancho = texture(grano, mundo.xz * 0.0065).r;
	float cerca = 1.0 - smoothstep(12.0, 95.0, length(VERTEX));
	vec3 n = normalize(normal_mundo);
	float ondas = 0.0;
	if (cerca > 0.0) {
		float h = arena(mundo.xz);
		vec2 cuesta = vec2(arena(mundo.xz + vec2(0.12, 0.0)) - h, arena(mundo.xz + vec2(0.0, 0.12)) - h);
		n = normalize(n - vec3(cuesta.x, 0.0, cuesta.y) * 2.4 * cerca);
		ondas = (h - 0.67) * 0.22 * cerca;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 color = COLOR.rgb * (0.80 + 0.18 * fino + 0.22 * ancho + ondas);
	// Pasto: verde a manchas en lo bajo y llano, más tupido junto al cauce
	float cauce = abs(mundo.x - 130.0 * sin(mundo.z / 520.0) - 60.0 * sin(mundo.z / 210.0 + 1.0));
	float pasto = smoothstep(0.36, 0.66, ancho * 0.75 + fino * 0.25 + 0.20 * smoothstep(190.0, 20.0, cauce)) * smoothstep(110.0, 40.0, mundo.y) * smoothstep(0.90, 0.98, normal_mundo.y) * smoothstep(4.0, 16.0, cauce);
	color = mix(color, vec3(0.40, 0.43, 0.24) * (0.70 + 0.55 * fino), pasto * 0.62);
	// Ladera empinada: roca con vetas que siguen la altura
	float pared = smoothstep(0.93, 0.74, normal_mundo.y);
	if (pared > 0.0) {
		float torcer = 9.0 * ancho + 2.5 * fino;
		float veta = texture(grano, vec2(mundo.x * 0.0031 + mundo.z * 0.0023, (mundo.y + torcer) * 0.013)).r;
		float grieta = texture(grano, vec2(mundo.z * 0.0067 - mundo.x * 0.0049, (mundo.y - torcer) * 0.0052)).r;
		color *= mix(1.0, 0.60 + 0.30 * veta + 0.40 * smoothstep(0.30, 0.66, grieta), pared);
	}
	// Camino de tierra que baja serpenteando, con dos huellas
	float centro = 8.0 + 46.0 * sin(mundo.z / 95.0 + 0.6) + 60.0 * sin(mundo.z / 340.0);
	float fuera = abs(mundo.x - centro + 3.0 * (fino - 0.5));
	float camino = smoothstep(3.6, 2.2, fuera) * smoothstep(1035.0, 1000.0, mundo.z);
	float huella = smoothstep(0.5, 0.2, abs(fuera - 0.95));
	color = mix(color, vec3(0.74, 0.65, 0.53) * (0.86 + 0.2 * fino - 0.10 * huella), camino * 0.9);
	// Piedra menuda cerca de la cámara
	if (cerca > 0.0) {
		float grava = texture(grano, mundo.xz * 1.35).r * 0.6 + texture(grano, mundo.xz * 3.1).r * 0.4;
		color *= mix(1.0, 0.80 + 0.40 * grava, cerca);
	}
	// Mojado: más oscuro y apenas brillante
	vec3 gris = vec3(dot(color, vec3(0.3, 0.5, 0.2)));
	ALBEDO = mix(color, mix(color, gris, 0.22) * 0.90, mojado);
	ROUGHNESS = 0.6;
}
