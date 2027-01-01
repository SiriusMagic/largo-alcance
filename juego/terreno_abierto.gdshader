// Suelo del territorio abierto. El color sale de la altura y de la cuesta; los caminos, de una imagen que dice a cuántos metros quedan.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform float mojado = 0.0;
uniform float medio = 1280.0;
uniform sampler2D grano : repeat_enable, filter_linear_mipmap;
uniform sampler2D huella : repeat_disable, filter_linear;
varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = NORMAL;
}

float arena(vec2 p) {
	return 0.6 * texture(grano, p * vec2(0.07, 0.16)).r + 0.75 * texture(grano, p.yx * 0.42).r;
}

void fragment() {
	float fino = texture(grano, mundo.xz * 0.055).r;
	float ancho = texture(grano, mundo.xz * 0.0065).r;
	float grande = texture(grano, mundo.zx * 0.0017).r;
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
	vec3 color = mix(vec3(0.78, 0.647, 0.482), vec3(0.67, 0.53, 0.384), smoothstep(20.0, 150.0, mundo.y));
	color = mix(color, vec3(0.49, 0.416, 0.349), smoothstep(0.90, 0.70, normal_mundo.y));
	color = mix(color, vec3(0.91, 0.863, 0.796), smoothstep(330.0, 430.0, mundo.y) * smoothstep(0.6, 0.8, normal_mundo.y));
	color *= 0.80 + 0.18 * fino + 0.22 * ancho + 0.20 * (grande - 0.5) + ondas;
	// Pasto: verde a manchas en lo bajo y llano, más tupido junto al cauce
	float lecho = abs(mundo.x - 300.0 - 170.0 * sin(mundo.z / 430.0 + 2.2) - 62.0 * sin(mundo.z / 168.0));
	float pasto = smoothstep(0.36, 0.66, ancho * 0.75 + fino * 0.25 + 0.20 * smoothstep(190.0, 20.0, lecho)) * smoothstep(110.0, 40.0, mundo.y) * smoothstep(0.90, 0.98, normal_mundo.y) * smoothstep(4.0, 16.0, lecho);
	color = mix(color, vec3(0.40, 0.43, 0.24) * (0.70 + 0.55 * fino), pasto * 0.62);
	color = mix(color, vec3(0.90, 0.81, 0.65) * (0.72 + 0.3 * fino), smoothstep(15.0, 6.0, lecho) * 0.55);
	// Ladera empinada: roca con vetas que siguen la altura
	float pared = smoothstep(0.93, 0.74, normal_mundo.y);
	if (pared > 0.0) {
		float torcer = 9.0 * ancho + 2.5 * fino;
		float veta = texture(grano, vec2(mundo.x * 0.0031 + mundo.z * 0.0023, (mundo.y + torcer) * 0.013)).r;
		float grieta = texture(grano, vec2(mundo.z * 0.0067 - mundo.x * 0.0049, (mundo.y - torcer) * 0.0052)).r;
		color *= mix(1.0, 0.60 + 0.30 * veta + 0.40 * smoothstep(0.30, 0.66, grieta), pared);
	}
	// Caminos de tierra, con dos huellas
	vec2 uv = (mundo.xz + medio) / (medio * 2.0);
	if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
		float fuera = texture(huella, uv).r * 16.0 + 2.0 * (fino - 0.5);
		float camino = smoothstep(3.9, 2.4, fuera);
		float surco = smoothstep(0.6, 0.2, abs(fuera - 1.2)) * cerca;
		color = mix(color, vec3(0.74, 0.65, 0.53) * (0.86 + 0.2 * fino - 0.10 * surco), camino * 0.9);
	}
	if (cerca > 0.0) {
		float grava = texture(grano, mundo.xz * 1.35).r * 0.6 + texture(grano, mundo.xz * 3.1).r * 0.4;
		color *= mix(1.0, 0.80 + 0.40 * grava, cerca);
	}
	vec3 gris = vec3(dot(color, vec3(0.3, 0.5, 0.2)));
	ALBEDO = mix(color, mix(color, gris, 0.22) * 0.90, mojado);
	ROUGHNESS = 0.6;
}
