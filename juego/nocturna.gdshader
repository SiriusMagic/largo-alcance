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

float azar(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(aspecto, 1.0);
	float r = length(p);
	float luz = dot(texture(pantalla, SCREEN_UV).rgb, vec3(0.30, 0.50, 0.20));
	luz = 1.0 - exp(-luz * ganancia);
	luz = luz * 0.92 + 0.035;
	float grano = azar(floor(SCREEN_UV / SCREEN_PIXEL_SIZE / 2.0) + floor(instante * 24.0) * 7.13) - 0.5;
	luz += grano * (0.13 - 0.07 * luz);
	if (bateria < 0.15) {
		luz *= 0.62 + 0.38 * step(0.35, azar(vec2(floor(instante * 13.0), 3.0)));
	}
	luz = mix(luz, 1.0, destello * (1.0 - 0.35 * smoothstep(0.0, 0.5, r)));
	vec3 color = fosforo * luz + vec3(0.55) * smoothstep(0.82, 1.15, luz);
	float borde = smoothstep(0.66 * tubo, 0.60 * tubo, r) * (1.0 - 0.35 * smoothstep(0.35 * tubo, 0.62 * tubo, r));
	COLOR = vec4(color * mix(1.0, borde, circulo), 1.0);
}
