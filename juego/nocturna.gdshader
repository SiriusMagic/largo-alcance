// Gafas de visión nocturna: aclara, tiñe de fósforo, mete grano y recorta la vista en un círculo.
shader_type canvas_item;

uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 fosforo = vec3(0.45, 1.0, 0.50);
uniform float ganancia = 3.4;
uniform float tubo = 1.0;         // más chico en el visor de mano, que tiene un solo tubo
uniform float circulo = 1.0;      // 0 dentro del lente, que ya es redondo
uniform float destello = 0.0;     // 0 a 1: una luz fuerte que quema la imagen
uniform float bateria = 1.0;      // por debajo de 0.15 parpadea
uniform float aspecto = 1.7778;
uniform float instante = 0.0;
uniform float realce = 3.2;       // la térmica no depende de la luz: de noche se levanta
uniform float termica = 0.0;      // 1: lo tibio en blanco y lo demás en gris oscuro
uniform float grano = 0.0;        // puesto en la mira, cuánto ruido suma el sensor: 0 a 1 según el aumento
uniform float digital = 1.0;      // zoom digital de la térmica: 1 = nada. Sube el tamaño del píxel y el grano

float azar(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(aspecto, 1.0);
	float r = length(p);
	if (termica > 0.5) {
		// Zoom digital: la imagen se parte en cuadros, más grandes con cada aumento. Se mide sobre 1080 de alto
		float pasos = log2(max(digital, 1.0));
		vec2 cuadro = SCREEN_PIXEL_SIZE * max(1.0, (1.0 + 1.1 * pasos) / (1080.0 * SCREEN_PIXEL_SIZE.y));
		vec2 uv = pasos > 0.0 ? (floor(SCREEN_UV / cuadro) + 0.5) * cuadro : SCREEN_UV;
		vec3 c = texture(pantalla, uv).rgb;
		// Un poco de los vecinos: la imagen térmica es suave
		vec2 q = max(SCREEN_PIXEL_SIZE * 1.6, cuadro * 0.5);
		vec3 junto = (texture(pantalla, uv + q).rgb + texture(pantalla, uv - q).rgb + texture(pantalla, uv + vec2(q.x, -q.y)).rgb + texture(pantalla, uv + vec2(-q.x, q.y)).rgb) * 0.25;
		vec3 m = mix(c, junto, 0.45);
		float calor = max(0.0, min(m.r, m.b) - m.g * 1.15);
		float gris = 1.0 - exp(-dot(m, vec3(0.30, 0.59, 0.11)) * realce);
		float g = 0.07 + 0.30 * gris;
		g = mix(g, 0.46 + 0.56 * calor, smoothstep(0.10, 0.34, calor));
		vec2 punto = pasos > 0.0 ? floor(SCREEN_UV / cuadro) : floor(SCREEN_UV / SCREEN_PIXEL_SIZE / 2.0);
		g += (azar(punto + floor(instante * 20.0) * 5.7) - 0.5) * 0.045 * (1.0 + 0.25 * pasos + 0.5 * grano);
		// Cada columna del sensor lee un poco distinto, y cambia de a poco
		g += (azar(vec2(punto.x, floor(instante * 0.7))) - 0.5) * 0.022 * grano;
		if (bateria < 0.15) {
			g *= 0.62 + 0.38 * step(0.35, azar(vec2(floor(instante * 13.0), 3.0)));
		}
		COLOR = vec4(vec3(g) * vec3(0.97, 0.99, 1.02), 1.0);
	} else {
	float luz = dot(texture(pantalla, SCREEN_UV).rgb, vec3(0.30, 0.50, 0.20));
	luz = 1.0 - exp(-luz * ganancia);
	luz = luz * 0.92 + 0.035;
	float grueso = azar(floor(SCREEN_UV / SCREEN_PIXEL_SIZE / 2.0) + floor(instante * 24.0) * 7.13) - 0.5;
	luz += grueso * (0.13 - 0.07 * luz) * (1.0 + 0.6 * grano);
	// Chispas sueltas, como en los visores de verdad con poca luz
	luz += grano * 0.40 * step(0.9985, azar(floor(SCREEN_UV / SCREEN_PIXEL_SIZE / 3.0) + floor(instante * 18.0) * 3.77)) * (1.0 - luz);
	if (bateria < 0.15) {
		luz *= 0.62 + 0.38 * step(0.35, azar(vec2(floor(instante * 13.0), 3.0)));
	}
	luz = mix(luz, 1.0, destello * (1.0 - 0.35 * smoothstep(0.0, 0.5, r)));
	vec3 color = fosforo * luz + vec3(0.55) * smoothstep(0.82, 1.15, luz);
	float borde = smoothstep(0.66 * tubo, 0.60 * tubo, r) * (1.0 - 0.35 * smoothstep(0.35 * tubo, 0.62 * tubo, r));
	COLOR = vec4(color * mix(1.0, borde, circulo), 1.0);
	}
}
