shader_type spatial;
// El campamento, calculado una vez con luz de verdad en cuatro pasadas: día, noche, farol y fuego. Aquí se suman y el fuego tiembla.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
uniform sampler2D dia : filter_linear_mipmap, repeat_disable;
uniform sampler2D noche : filter_linear_mipmap, repeat_disable;
uniform sampler2D farol : filter_linear_mipmap, repeat_disable;
uniform sampler2D fuego : filter_linear_mipmap, repeat_disable;
uniform vec3 de_dia = vec3(1.0);
uniform float de_noche = 0.0;
uniform float luz_farol = 0.0;
uniform float luz_fuego = 0.0;
uniform float oscuro = 1.0;
uniform float borroso = 0.0;
uniform float lluvia = 0.0;
uniform vec2 sobra = vec2(1.5, 1.6);     // el telón es más grande que la foto: lo de afuera es su reflejo

float azar(float n) { return fract(sin(n * 91.345) * 47453.5453); }

vec3 desenfocado(sampler2D t, vec2 uv) {
	if (borroso < 0.05) return (texture(t, uv).rgb);
	vec3 s = vec3(0.0);
	float r = exp2(borroso) * 0.00045;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854 + 0.3;
		s += (textureLod(t, uv + vec2(cos(a), sin(a) * 2.333) * r * (1.0 + 0.6 * float(i % 2)), borroso).rgb);
	}
	return s / 8.0;
}

void fragment() {
	vec2 uv = (UV - 0.5) * sobra + 0.5;
	uv = 1.0 - abs(1.0 - abs(uv));
	vec3 d = desenfocado(dia, uv);
	vec3 c = d * de_dia;
	if (de_noche > 0.0) c += desenfocado(noche, uv) * de_noche;
	if (luz_farol > 0.0) c += desenfocado(farol, uv) * luz_farol;
	if (luz_fuego > 0.0) c += desenfocado(fuego, uv) * luz_fuego;
	float llueve = lluvia * clamp(1.0 - borroso * 0.35, 0.0, 1.0);
	if (lluvia > 0.0) {
		// Llueve afuera: se ve contra lo claro, y del borde de la lona gotea
		float afuera = smoothstep(0.05, 0.22, dot(d, vec3(0.33))) * smoothstep(0.13, 0.17, uv.y) * (1.0 - smoothstep(0.60, 0.80, uv.y));
		float s = 0.0;
		for (int k = 0; k < 3; k++) {
			float f = float(k);
			vec2 p = vec2((uv.x + uv.y * 0.05) * (300.0 + 150.0 * f), uv.y * (6.0 + 2.5 * f));
			float col = floor(p.x);
			float cae = fract(p.y - TIME * (3.6 - 0.6 * f) + azar(col + f * 17.0) * 9.0);
			s += smoothstep(0.80, 1.0, cae) * step(0.45, azar(col * 1.7 + f)) * smoothstep(0.5, 0.15, abs(fract(p.x) - 0.5)) * (0.55 - 0.12 * f);
		}
		c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.86, 0.94, 1.05), 0.45 * lluvia) * (1.0 - 0.22 * lluvia);
		c += s * afuera * llueve * (0.20 * de_dia + 0.02 + 0.05 * de_noche);
	}
	ALBEDO = c * oscuro;
}
