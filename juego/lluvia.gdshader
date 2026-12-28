// Lluvia fina en tres distancias, inclinada por el viento. Es un solo dibujo sobre la pantalla.
shader_type canvas_item;

uniform float fuerza = 1.0;
uniform float inclinar = 0.18;
uniform float aspecto = 1.78;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float capa(vec2 uv, float columnas, float largo, float rapidez, float cuanto) {
	uv.x += uv.y * inclinar;
	float columna = floor(uv.x * columnas);
	float suerte = azar(vec2(columna, columnas));
	float y = uv.y / largo - TIME * rapidez * (0.8 + 0.5 * suerte) + suerte * 17.0;
	float gota = floor(y);
	float hay = step(1.0 - cuanto, azar(vec2(columna, gota)));
	float x = abs(fract(uv.x * columnas) - (0.2 + 0.6 * azar(vec2(gota, columna)))) * 2.0;
	float t = fract(y);
	return hay * smoothstep(0.09, 0.0, x) * smoothstep(0.0, 0.55, t) * smoothstep(1.0, 0.85, t);
}

void fragment() {
	vec2 uv = vec2(UV.x * aspecto, UV.y);
	float g = capa(uv, 26.0, 0.17, 7.5, 0.10) * 0.30;
	g += capa(uv + 3.7, 55.0, 0.10, 8.5, 0.13) * 0.24;
	g += capa(uv + 9.1, 105.0, 0.06, 9.0, 0.16) * 0.15;
	COLOR = vec4(0.86, 0.90, 0.93, g * fuerza);
}
