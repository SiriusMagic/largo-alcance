shader_type spatial;
// Tela del soldado: manchas del camuflaje, trama de los hilos, sombra en los pliegues y desgaste en los filos.
// COLOR trae lo calculado al modelar: r sombra, g cuánto sobresale, b sombra con sombrero, a = 0 donde la tela se cortó y se ve piel.
render_mode cull_disabled;
uniform vec3 tono_a : source_color = vec3(0.5);
uniform vec3 tono_b : source_color = vec3(0.4);
uniform vec3 tono_c : source_color = vec3(0.3);
uniform vec3 tono_d : source_color = vec3(0.6);
uniform vec3 piel : source_color = vec3(0.45, 0.28, 0.2);
uniform sampler2D manchas : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform sampler2D trama : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float liso = 0.0;
uniform float escala = 1.7;
uniform float hilos = 26.0;
uniform float relieve = 0.75;
uniform float aspereza = 0.92;
uniform float brillo = 0.22;
uniform float sombrero = 0.0;
uniform float claro = 0.0;        // tope a la sombra calculada: la del pecho se pensó con un chaleco encima
uniform float encoge = 0.0;      // metros hacia adentro, o hacia afuera si es negativo: la gorra sobre el pelo

void vertex() {
	VERTEX -= NORMAL * encoge;
}

void fragment() {
	vec4 m = texture(manchas, UV * escala);
	vec4 fina = texture(manchas, UV * escala * 5.3 + 0.37);
	vec3 c = mix(tono_a, tono_b, m.r);
	c = mix(c, tono_c, m.g);
	c = mix(c, tono_d, m.b * 0.9);
	c = mix(c, tono_a * (0.94 + 0.10 * m.r + 0.06 * m.g), liso);
	// Manchas que se funden, como la tela lavada, y nada de amarillo chillón
	c = mix(mix(tono_a, (tono_a + tono_b + tono_c + tono_d) * 0.25, 1.0 - liso), c, mix(0.66, 1.0, liso));
	c = mix(c, vec3(dot(c, vec3(0.34, 0.40, 0.26))), 0.16) * vec3(0.80, 0.765, 0.725);
	c *= 0.95 + 0.07 * fina.r + 0.04 * fina.g;
	float som = max(mix(COLOR.r, COLOR.b, sombrero), claro);
	float filo = smoothstep(0.58, 0.95, COLOR.g);
	c = mix(c, c * 1.35 + 0.02, filo * 0.45);
	c *= mix(0.42, 1.0, smoothstep(0.0, 0.85, som));
	ALBEDO = mix(piel * mix(0.6, 1.0, som), c, step(0.5, COLOR.a));
	NORMAL_MAP = texture(trama, UV * hilos).rgb;
	NORMAL_MAP_DEPTH = relieve;
	ROUGHNESS = aspereza;
	SPECULAR = brillo;
	AO = mix(0.35, 1.0, som);
	AO_LIGHT_AFFECT = 0.35;
}
