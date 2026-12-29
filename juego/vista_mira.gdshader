// Lo que rodea al lente: el mundo a simple vista, borroso y oscuro, y la sombra que se corre dentro del tubo.
shader_type canvas_item;

uniform sampler2D afuera : source_color, repeat_disable, filter_linear;
uniform vec2 pantalla = vec2(1920.0, 1080.0);
uniform vec2 centro = vec2(960.0, 610.0);
uniform float radio = 308.0;
uniform vec2 corre = vec2(0.0);         // cuánto se giró desde que se tomó la imagen de afuera
uniform float sobra = 1.25;             // la imagen de afuera es más grande que la pantalla
uniform float hay_afuera = 0.0;
uniform vec2 ojo = vec2(0.0);           // -1 a 1: hacia dónde se corre la sombra
uniform float libre = 0.86;             // parte del radio sin sombra
uniform vec3 fosforo = vec3(0.45, 1.0, 0.5);
uniform float ganancia = 0.0;           // con gafas en el casco, afuera también se ve en fósforo
uniform float arena = 0.0;
uniform float llueve = 0.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rayas(vec2 uv, float columnas, float largo, float cuanto) {
	uv.x += uv.y * 0.12;
	float columna = floor(uv.x * columnas);
	float suerte = azar(vec2(columna, columnas));
	float y = uv.y / largo - TIME * 8.0 * (0.8 + 0.5 * suerte) + suerte * 17.0;
	float gota = floor(y);
	float hay = step(1.0 - cuanto, azar(vec2(columna, gota)));
	float x = abs(fract(uv.x * columnas) - 0.5) * 2.0;
	return hay * smoothstep(0.16, 0.0, x) * smoothstep(0.0, 0.55, fract(y)) * smoothstep(1.0, 0.85, fract(y));
}

void fragment() {
	vec2 p = UV * pantalla;
	vec2 d = (p - centro) / radio;
	float r = length(d);
	if (r > 1.0) {
		vec2 uv = (UV - 0.5 + corre) / sobra + 0.5;
		vec2 paso = vec2(pantalla.y / pantalla.x, 1.0) * 0.0060;
		vec3 c = texture(afuera, uv).rgb * 2.0;
		for (int i = 0; i < 6; i++) {
			float a = float(i) * 1.0472;
			vec2 v = vec2(cos(a), sin(a));
			c += texture(afuera, uv + v * paso).rgb + texture(afuera, uv + vec2(-v.y, v.x) * paso * 0.5).rgb;
		}
		c = mix(vec3(0.02), c / 14.0, hay_afuera);
		c = mix(c, vec3(0.72, 0.56, 0.36), arena);
		if (ganancia > 0.0) {
			float luz = 1.0 - exp(-dot(c, vec3(0.30, 0.50, 0.20)) * ganancia);
			c = fosforo * (luz * 0.92 + 0.035);
		} else if (llueve > 0.0) {
			vec2 q = vec2(UV.x * pantalla.x / pantalla.y, UV.y);
			c += vec3(0.86, 0.90, 0.93) * (rayas(q, 26.0, 0.17, 0.10) * 0.22 + rayas(q + 3.7, 55.0, 0.10, 0.13) * 0.16) * llueve;
		}
		// Oscuro, sin llegar al negro, y más cerca de los cantos de la pantalla
		c *= 0.58 * mix(1.0, 0.62, smoothstep(0.35, 0.75, length((UV - 0.5) * vec2(1.0, 0.8))));
		COLOR = vec4(c, 1.0);
	} else {
		float s = length(d - ojo);
		float negro = smoothstep(libre, 1.0, s);
		negro = negro * negro * (3.0 - 2.0 * negro);
		// Un filo oscuro pegado al vidrio, siempre
		negro = max(negro, 0.85 * smoothstep(0.955, 1.0, r));
		COLOR = vec4(0.0, 0.0, 0.0, negro);
	}
}
