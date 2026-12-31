// La imagen de la cámara del dron, en una sola pasada: 0 óptica, 1 gris y 2 térmica.
shader_type canvas_item;

uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform int modo = 2;
uniform float realce = 1.0;               // de noche se levanta lo oscuro: 1 de día
uniform vec2 franja = vec2(0.02, 0.88);   // de qué luz a cuál se reparte el gris de lo frío
uniform float aspecto = 1.7778;
uniform float instante = 0.0;
uniform float enlace = 1.0;               // al conectar, la señal entra con ruido

float azar(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float es_calor(vec3 c) {
	return smoothstep(0.16, 0.36, c.r - c.g) * smoothstep(0.10, 0.02, c.g - 0.45 * c.r) * step(0.30, c.r);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 p = (uv - 0.5) * vec2(aspecto, 1.0);
	vec3 c = texture(pantalla, uv).rgb;
	float marca = 0.0;
	float calor = 0.0;
	if (modo == 2) {
		marca = es_calor(c);
		calor = marca * clamp(c.b / max(c.r, 0.01), 0.0, 1.0);
		// Lo tibio se derrama un poco: así alguien de pocos píxeles no se pierde
		vec2 q = SCREEN_PIXEL_SIZE * max(1.0, 1.3 / (1080.0 * SCREEN_PIXEL_SIZE.y));
		for (int k = 0; k < 4; k++) {
			vec3 v = texture(pantalla, uv + q * vec2(k < 2 ? 1.0 : -1.0, (k & 1) == 0 ? 1.0 : -1.0)).rgb;
			float m = es_calor(v) * 0.85;
			if (m > marca) {
				marca = m;
				calor = clamp(v.b / max(v.r, 0.01), 0.0, 1.0);
			}
		}
	}
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	float alta = 1.0 - exp(-luma * realce);
	luma = mix(luma, alta, step(1.01, realce));
	vec3 sale;
	if (modo == 0) {
		sale = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, 0.86);
	} else if (modo == 1) {
		sale = vec3(pow(clamp(luma * 1.25 + 0.04, 0.0, 1.0), 0.92));
	} else {
		float frio = mix(0.06, 0.52, smoothstep(franja.x, franja.y, luma));
		float g = mix(frio, calor, marca);
		sale = vec3(g) * mix(vec3(0.94, 0.98, 1.04), vec3(1.0), smoothstep(0.1, 0.6, g));
	}
	if (modo > 0) {
		sale += (azar(floor(uv / SCREEN_PIXEL_SIZE / 1.5) + floor(instante * 24.0) * 5.7) - 0.5) * 0.035;
	}
	// Renglones del sensor, viñeta y los bordes negros del visor
	sale *= 1.0 - 0.035 * step(0.5, fract(uv.y / SCREEN_PIXEL_SIZE.y / 4.0));
	sale *= 1.0 - 0.55 * smoothstep(0.45, 0.92, length(p));
	float borde = abs(uv.x - 0.5) + 0.035 * pow(abs(p.y) * 2.0, 3.0);
	sale *= smoothstep(0.505, 0.480, borde);
	sale = mix(vec3(azar(floor(uv / SCREEN_PIXEL_SIZE / 3.0) + floor(instante * 30.0)) * 0.35), sale, enlace);
	COLOR = vec4(sale, 1.0);
}
