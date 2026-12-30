// Suelo nevado: blanco con sombras azules, ondas del viento, roca donde la ladera es empinada, senda pisada y el lago helado.
shader_type spatial;
render_mode diffuse_lambert_wrap;

uniform float mojado = 0.0;
uniform sampler2D grano : repeat_enable, filter_linear_mipmap;
uniform vec4 lago;        // centro x, z y medio largo, medio ancho
uniform float polvo = 0.0;   // con ventisca la senda y la roca se tapan
varying vec3 mundo;
varying vec3 normal_mundo;
varying float senda;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = NORMAL;
}

void fragment() {
	float d = length(VERTEX);
	float fino = texture(grano, mundo.xz * 0.075).r;
	float ancho = texture(grano, mundo.xz * 0.0085).r;
	float cerca = 1.0 - smoothstep(14.0, 90.0, d);
	// Ondas que deja el viento, solo de cerca
	float onda = texture(grano, vec2(mundo.x + mundo.z * 0.6, (mundo.z - mundo.x * 0.6) * 0.28) * 0.09).r;
	vec3 color = mix(vec3(0.68, 0.71, 0.76), vec3(0.86, 0.87, 0.88), smoothstep(0.25, 0.75, ancho * 0.55 + fino * 0.45));
	color *= mix(1.0, 0.86 + 0.28 * onda, cerca * 0.9);
	vec3 n = normalize(normal_mundo);
	// Roca en lo empinado
	float roca = smoothstep(0.80, 0.66, n.y + (fino - 0.5) * 0.22 + (ancho - 0.5) * 0.10) * (1.0 - 0.5 * polvo);
	vec3 piedra = mix(vec3(0.20, 0.21, 0.23), vec3(0.37, 0.37, 0.38), texture(grano, mundo.zy * vec2(0.05, 0.12) + mundo.x * 0.03).r);
	color = mix(color, piedra, roca);
	// La senda, la misma cuenta que Nieve.senda()
	float eje = 60.0 * sin(mundo.z / 250.0 + 0.4) + 26.0 * sin(mundo.z / 97.0) - 185.0 * exp(-pow((mundo.z - lago.y) / 190.0, 2.0));
	float pisada = (1.0 - smoothstep(1.4, 2.9, abs(mundo.x - eje) + (fino - 0.5) * 1.6)) * (1.0 - 0.6 * polvo) * step(-400.0, mundo.z);
	color = mix(color, color * vec3(0.80, 0.83, 0.88) * (0.85 + 0.3 * fino), pisada);
	// El lago: hielo azul con vetas y nieve barrida encima
	vec2 q = (mundo.xz - lago.xy) / lago.zw;
	float dentro = length(q) + 0.07 * sin(atan(q.y, q.x) * 5.0 + 1.0);
	float hielo = 1.0 - smoothstep(0.93, 1.03, dentro + (fino - 0.5) * 0.10);
	float vetas = smoothstep(0.035, 0.0, abs(texture(grano, mundo.xz * 0.021).r - 0.5)) * 0.8 + smoothstep(0.02, 0.0, abs(texture(grano, mundo.zx * 0.05 + 0.3).r - 0.47)) * 0.5;
	float barrida = smoothstep(0.50, 0.66, ancho * 0.6 + onda * 0.4 + 0.25 * polvo);
	vec3 azul = mix(vec3(0.27, 0.42, 0.50), vec3(0.44, 0.59, 0.66), fino) + vetas * vec3(0.22, 0.24, 0.24);
	color = mix(color, mix(azul, vec3(0.72, 0.78, 0.84), barrida * 0.85), hielo);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + vec3((fino - 0.5) * 0.10, 0.0, (onda - 0.5) * 0.16) * cerca * (1.0 - hielo)), 0.0)).xyz);
	ALBEDO = color;
	ROUGHNESS = mix(0.9, 0.22, hielo * (1.0 - barrida));
	SPECULAR = mix(0.12, 0.5, hielo * (1.0 - barrida));
}
