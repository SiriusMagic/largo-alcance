// Copos en tres distancias que caen de lado con el viento. Es un solo dibujo sobre la pantalla. Con ventisca, además, un velo blanco.
shader_type canvas_item;

uniform float fuerza = 1.0;       // cuántos copos
uniform float velo = 0.0;         // ventisca
uniform float inclinar = 0.18;
uniform float rapidez = 1.0;
uniform float aspecto = 1.78;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float capa(vec2 uv, float celdas, float baja, float tam, float cuanto) {
	uv.y -= TIME * baja * rapidez;
	uv.x += uv.y * inclinar + sin(uv.y * 3.0 + TIME * 0.7) * 0.012;
	vec2 g = uv * celdas;
	vec2 id = floor(g);
	float hay = step(1.0 - cuanto, azar(id));
	vec2 c = vec2(0.25 + 0.5 * azar(id + 7.3), 0.25 + 0.5 * azar(id + 3.1));
	vec2 r = fract(g) - c;
	r.y *= 1.0 / (1.0 + 0.8 * velo);
	return hay * smoothstep(tam, tam * 0.35, length(r));
}

void fragment() {
	vec2 uv = vec2(UV.x * aspecto, UV.y);
	float g = capa(uv, 7.0, 0.42, 0.085, 0.30 * fuerza) * 0.75;
	g += capa(uv + 3.7, 15.0, 0.30, 0.10, 0.34 * fuerza) * 0.65;
	g += capa(uv + 9.1, 31.0, 0.20, 0.12, 0.38 * fuerza) * 0.50;
	float racha = 0.5 + 0.5 * sin(uv.x * 2.1 + uv.y * 3.3 + TIME * 1.9) * sin(uv.y * 5.0 - TIME * 1.1);
	COLOR = vec4(0.93, 0.95, 0.98, min(1.0, g * (0.55 + 0.45 * fuerza)) + velo * (0.10 + 0.13 * racha) * (1.0 - g));
}
