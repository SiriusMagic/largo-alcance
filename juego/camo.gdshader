shader_type spatial;
// Pintura del arma: el dibujo se proyecta desde el costado y desde arriba, así corre parejo por todas las piezas.
uniform sampler2D dibujo : source_color, repeat_enable, filter_linear_mipmap;
uniform float escala = 4.0;
uniform float aspereza = 0.7;
uniform float metal = 0.0;
uniform float brilla = 0.0;
uniform float horneado = 0.0;   // 1: los vértices traen sombra y filo gastado
uniform bool a_lo_largo_y = true;
varying vec3 suyo;
varying vec3 cara;

void vertex() {
	suyo = VERTEX;
	cara = abs(NORMAL);
}

void fragment() {
	float largo = a_lo_largo_y ? suyo.y : suyo.z;
	float alto = a_lo_largo_y ? suyo.z : suyo.y;
	float arriba = a_lo_largo_y ? cara.z : cara.y;
	float lado = smoothstep(0.35, 0.65, cara.x / max(cara.x + arriba, 0.001));
	vec3 c = mix(texture(dibujo, vec2(largo, suyo.x) * escala).rgb, texture(dibujo, vec2(largo, alto) * escala).rgb, lado);
	vec3 base = c;
	float filo = smoothstep(0.60, 0.92, COLOR.g) * horneado;
	c = mix(c, c * 1.35 + 0.05, filo * 0.45);
	ALBEDO = c * mix(1.0, mix(0.34, 1.0, COLOR.r), horneado);
	EMISSION = brilla * base * smoothstep(0.30, 0.80, base.r);
	ROUGHNESS = clamp(aspereza - 0.12 * filo, 0.1, 1.0);
	METALLIC = metal;
	SPECULAR = 0.45;
}
