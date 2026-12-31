// El aire caliente entre la mira y el blanco: la imagen ondula y sube, corrida por el viento. Solo mueve lo que se ve, no a dónde va la bala.
shader_type canvas_item;

uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform float calor = 0.0;      // 0 a 1
uniform float corre = 0.0;      // cuánto la inclina el viento de lado
uniform float instante = 0.0;
uniform float alto = 1080.0;    // de la pantalla, en los mismos píxeles que el vidrio
uniform float radio = 250.0;

vec2 azar2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

vec2 onda(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar2(i), azar2(i + vec2(1.0, 0.0)), f.x), mix(azar2(i + vec2(0.0, 1.0)), azar2(i + vec2(1.0, 1.0)), f.x), f.y) - 0.5;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) { discard; }
	// Sube despacio y se va de lado; más ancha que alta, como el aire sobre el suelo caliente
	vec2 q = p * vec2(3.2, 7.0) + vec2(-corre * instante, instante * 1.5);
	vec2 d = onda(q) + 0.55 * onda(q * 2.3 + vec2(4.7, instante * 0.9));
	// Cerca del borde de arriba casi no se nota: el calor sale del suelo. Y en el filo se apaga para no traer lo de afuera
	float fuerza = calor * mix(0.55, 1.0, smoothstep(-0.7, 0.4, p.y)) * smoothstep(1.0, 0.88, r);
	vec2 va = d * vec2(0.45, 1.0) * fuerza * 0.055 * radio / alto;
	va.x *= SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y;
	vec3 c = texture(pantalla, SCREEN_UV + va).rgb;
	// Un poco de desenfoque hacia donde ondula
	c = mix(c, texture(pantalla, SCREEN_UV + va * 1.9).rgb, 0.35 * min(1.0, fuerza * 1.5));
	COLOR = vec4(c, 1.0);
}
