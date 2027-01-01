// Lo que hace el aire entre la mira y el blanco, y el vidrio en su orilla: ondula con el calor, pierde contraste y filo con la distancia, y
// separa un poco los colores en el borde al acercar. Solo cambia lo que se ve, no a dónde va la bala. La retícula se dibuja después, nítida.
shader_type canvas_item;

uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform float calor = 0.0;      // 0 a 1
uniform float corre = 0.0;      // cuánto la inclina el viento de lado
uniform float instante = 0.0;
uniform float alto = 1080.0;    // de la pantalla, en los mismos píxeles que el vidrio
uniform float radio = 250.0;
uniform float velo = 0.0;       // parte del contraste que se lleva el aire de lejos
uniform vec3 aire = vec3(0.62, 0.66, 0.68);
uniform float suave = 0.0;      // píxeles de una pantalla de 1080 en que se ablanda el filo
uniform float borde = 0.0;      // 0 a 1: cuánto se nota la orilla del vidrio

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
	// En el filo todo se apaga, para no traer lo de afuera
	float adentro = smoothstep(1.0, 0.88, r);
	vec2 va = vec2(0.0);
	float fuerza = 0.0;
	if (calor > 0.0) {
		// Sube despacio y se va de lado; más ancha que alta, como el aire sobre el suelo caliente
		vec2 q = p * vec2(3.2, 7.0) + vec2(-corre * instante, instante * 1.5);
		vec2 d = onda(q) + 0.55 * onda(q * 2.3 + vec2(4.7, instante * 0.9));
		// Cerca del borde de arriba casi no se nota: el calor sale del suelo
		fuerza = calor * mix(0.55, 1.0, smoothstep(-0.7, 0.4, p.y)) * adentro;
		va = d * vec2(0.45, 1.0) * fuerza * 0.055 * radio / alto;
		va.x *= SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y;
	}
	vec2 uv = SCREEN_UV + va;
	vec3 c = texture(pantalla, uv).rgb;
	if (suave > 0.05) {
		// Cuatro muestras en cruz: ablanda el filo sin hacerlo una mancha
		vec2 k = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0) * suave / 1080.0 * adentro;
		vec3 s = texture(pantalla, uv + vec2(k.x, k.y * 0.4)).rgb + texture(pantalla, uv + vec2(-k.x, -k.y * 0.4)).rgb
			+ texture(pantalla, uv + vec2(-k.x * 0.4, k.y)).rgb + texture(pantalla, uv + vec2(k.x * 0.4, -k.y)).rgb;
		c = c * 0.36 + s * 0.16;
	}
	// Un poco de desenfoque hacia donde ondula
	if (fuerza > 0.0) {
		c = mix(c, texture(pantalla, SCREEN_UV + va * 1.9).rgb, 0.35 * min(1.0, fuerza * 1.5));
	}
	c = mix(c, aire, velo);
	// La orilla del vidrio: rojo y azul se separan y entra menos luz
	float o = borde * smoothstep(0.45, 1.0, r);
	if (o > 0.0) {
		vec2 k = p * vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, -1.0) * o * smoothstep(1.0, 0.94, r) * 3.2 / 1080.0;
		c.r = mix(c.r, mix(texture(pantalla, uv + k).r, aire.r, velo), 0.85);
		c.b = mix(c.b, mix(texture(pantalla, uv - k).b, aire.b, velo), 0.85);
		c *= 1.0 - 0.24 * o;
	}
	COLOR = vec4(c, 1.0);
}
