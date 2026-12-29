// El lente sucio: gotas que doblan la imagen, vaho y polvo. Al limpiarlo pasa un paño de lado a lado.
shader_type canvas_item;

uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform float gotas = 0.0;
uniform float vaho = 0.0;
uniform float polvo = 0.0;
uniform float pano = -1.0;      // de 0 a 1 mientras se limpia; -1 = no
uniform vec3 aire = vec3(0.62, 0.66, 0.68);

vec2 azar2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar2(i).x, azar2(i + vec2(1.0, 0.0)).x, f.x), mix(azar2(i + vec2(0.0, 1.0)).x, azar2(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

// Devuelve hacia dónde dobla la gota (xy), y cuánto cubre (z)
vec3 capa(vec2 p, float cuantas, float llenas, float corrida) {
	vec2 q = p * cuantas + corrida;
	vec2 celda = floor(q);
	vec2 a = azar2(celda + corrida * 7.0);
	vec2 b = azar2(celda * 1.7 + 11.0 + corrida);
	vec2 d = fract(q) - (0.28 + 0.44 * a);
	d.y *= 0.86 + 0.10 * d.y;
	float r = 0.10 + 0.17 * b.x;
	float hay = step(b.y, llenas);
	float l = length(d) / r;
	return vec3(-d / r * smoothstep(1.0, 0.4, l) * (0.4 + l), smoothstep(1.0, 0.82, l)) * hay;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.02) { discard; }
	// Por donde ya pasó el paño, está limpio
	float queda = pano < 0.0 ? 1.0 : smoothstep(-0.05, 0.10, p.x * 0.92 + 0.18 * p.y - (pano * 2.6 - 1.3));
	float g = gotas * queda;
	float v = clamp(vaho * queda * (0.55 + 0.75 * ruido(p * 2.1 + 3.0)) * (1.15 - 0.45 * r), 0.0, 1.0);
	float s = polvo * queda;
	vec3 k = capa(p, 4.0, g * 0.62, 0.0);
	vec3 m = capa(p, 9.0, g * 0.55, 5.3);
	k = k.z > 0.0 ? k : m;
	float seco = 1.0 - k.z;
	vec2 uv = SCREEN_UV + k.xy * vec2(1.0, -1.0) * 0.030 * k.z;
	vec2 paso = SCREEN_PIXEL_SIZE * (1.0 + 13.0 * v * seco + 5.0 * g);
	vec3 c = texture(pantalla, uv).rgb * 2.0;
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0472;
		vec2 d = vec2(cos(a), sin(a));
		c += texture(pantalla, uv + d * paso).rgb + texture(pantalla, uv + vec2(-d.y, d.x) * paso * 0.5).rgb;
	}
	c /= 14.0;
	c = mix(c, aire, 0.62 * v * seco);
	// Cada gota: canto oscuro y un punto de luz arriba
	float canto = k.z * smoothstep(0.35, 1.0, length(k.xy));
	c *= 1.0 - 0.35 * canto;
	c += aire * 0.30 * k.z * smoothstep(0.55, 0.95, -k.y) * step(k.x, 0.35);
	// Polvo: velo ocre con grano
	float grano = ruido(p * 46.0) * 0.6 + ruido(p * 17.0 + 9.0) * 0.4;
	c = mix(c, vec3(0.62, 0.50, 0.34) * max(max(aire.r, aire.g), 0.15) * 1.4, s * (0.18 + 0.62 * smoothstep(0.42, 0.80, grano)));
	if (pano >= 0.0) {
		// El paño, pegado al lente: un borrón gris verdoso
		float t = p.x * 0.92 + 0.18 * p.y + 0.05 * sin(p.y * 9.0) - (pano * 2.6 - 1.3);
		float tela = smoothstep(-0.03, 0.03, t) * smoothstep(0.78, 0.66, t);
		vec3 color = vec3(0.30, 0.32, 0.25) * max(max(aire.r, aire.g), 0.10) * (0.75 + 0.35 * ruido(p * vec2(7.0, 3.0) + pano * 5.0) + 0.10 * sin((p.x + p.y) * 90.0));
		c = mix(c, color, tela * 0.96);
	}
	COLOR = vec4(c, 1.0);
}
