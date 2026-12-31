// Cámara corporal: gran angular curvo, bordes con el color separado, cielo quemado, colores apagados y esquinas oscuras.
shader_type canvas_item;

uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform float aspecto = 1.7778;
uniform float cuanto = 1.0;
uniform float curva = 0.34;
uniform float fina = 1.0;        // 1: además, el grano y el color a cuadros de un video comprimido
uniform float sol = 1.0;
uniform float instante = 0.0;

float azar(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 forma = vec2(aspecto, 1.0);
	float esquina = length(forma) * 0.5;
	vec2 d = (UV - 0.5) * forma / esquina;       // 1 en las esquinas
	float r2 = dot(d, d);
	float k = curva;
	vec2 va = d * esquina / forma;
	float aparta = 0.0045 * r2;                  // cada color se curva un poco distinto
	float e = (1.0 + k * r2) / (1.0 + k);
	vec2 uv = 0.5 + va * e;
	vec3 c = texture(pantalla, uv).rgb;
	c.r = texture(pantalla, 0.5 + va * (e - aparta)).r;
	c.b = texture(pantalla, 0.5 + va * (e + aparta * 0.8)).b;
	c *= 1.0 + 0.10 * sol;
	float luz = dot(c, vec3(0.30, 0.59, 0.11));
	if (fina > 0.5) {
		// Un video comprimido guarda la luz fina y el color a cuadros
		vec2 cuadro = SCREEN_PIXEL_SIZE * 7.0;
		vec3 grueso = texture(pantalla, (floor(uv / cuadro) + 0.5) * cuadro).rgb;
		vec3 tinte = grueso - dot(grueso, vec3(0.30, 0.59, 0.11));
		c = mix(c, vec3(luz) + tinte, 0.35);
		c += (azar(floor(SCREEN_UV / SCREEN_PIXEL_SIZE / 2.0) + floor(instante * 24.0) * 7.13) - 0.5) * 0.035;
	}
	// Menos color, más contraste y lo claro quemado, como un sensor chico a pleno sol
	vec3 m = mix(vec3(luz), c, 0.66) * vec3(0.985, 1.0, 1.015);
	m = mix(m, m * m * (3.0 - 2.0 * min(m, vec3(1.0))), 0.45);
	m = mix(m, vec3(0.90, 0.905, 0.91), sol * smoothstep(0.50, 0.86, luz) * 0.85);
	m *= 1.0 - 0.78 * smoothstep(0.42, 1.06, sqrt(r2));
	COLOR = vec4(mix(c, m, cuanto), 1.0);
}
