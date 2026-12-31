// Suelo de la selva: hojarasca y musgo con manchas de sol que se cuelan entre las copas, y pasto en los claros.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform float mojado = 0.0;
uniform sampler2D grano : repeat_enable, filter_linear_mipmap;
uniform int cuantos = 6;
uniform vec3 claros[14];   // x, z y radio
uniform int pisados = 0;
uniform vec3 patio[12];    // tierra pisada de la finca: x, z y radio
varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = NORMAL;
}

void fragment() {
	float fino = texture(grano, mundo.xz * 0.075).r;
	float ancho = texture(grano, mundo.xz * 0.0085).r;
	float hojas = texture(grano, mundo.xz * 0.62).r * 0.6 + texture(grano, mundo.zx * 1.7).r * 0.4;
	float cerca = 1.0 - smoothstep(10.0, 70.0, length(VERTEX));
	vec3 tierra = mix(vec3(0.20, 0.155, 0.085), vec3(0.36, 0.27, 0.145), hojas);
	vec3 musgo = mix(vec3(0.13, 0.21, 0.065), vec3(0.27, 0.37, 0.12), fino);
	vec3 color = mix(tierra, musgo, smoothstep(0.30, 0.54, ancho * 0.6 + fino * 0.4));
	float abierto = 0.0;
	for (int i = 0; i < cuantos; i++) {
		abierto = max(abierto, 1.0 - smoothstep(claros[i].z - 9.0, claros[i].z + 7.0, distance(mundo.xz, claros[i].xy) + (fino - 0.5) * 8.0));
	}
	// Orilla de barro
	float orilla = smoothstep(2.2, -0.4, mundo.y);
	color = mix(color, vec3(0.33, 0.25, 0.165) * (0.8 + 0.4 * fino), orilla);
	color = mix(color, vec3(0.27, 0.33, 0.115) * (0.72 + 0.6 * hojas), abierto * (1.0 - orilla) * 0.8);
	float pisado = 0.0;
	for (int i = 0; i < pisados; i++) {
		pisado = max(pisado, 1.0 - smoothstep(patio[i].z - 3.0, patio[i].z + 2.5, distance(mundo.xz, patio[i].xy) + (fino - 0.5) * 6.0));
	}
	color = mix(color, vec3(0.43, 0.32, 0.20) * (0.78 + 0.45 * hojas), pisado * 0.9);
	// La sombra del bosque, con manchas de luz que se mueven apenas
	float sol = smoothstep(0.60, 0.74, texture(grano, mundo.xz * 0.034 + vec2(sin(TIME * 0.22), cos(TIME * 0.17)) * 0.004).r);
	color *= mix(0.62 + 0.70 * sol, 1.0, max(abierto, orilla * 0.8));
	color *= mix(1.0, 0.72 + 0.56 * hojas, cerca);
	vec3 n = normalize(normal_mundo);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = color * mix(1.0, 0.82, mojado);
	ROUGHNESS = 0.8;
}
