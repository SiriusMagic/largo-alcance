// Suelo del valle: color por vértice más un grano suave, con la luz repartida para que no corte.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform sampler2D grano : repeat_enable, filter_linear_mipmap;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fino = texture(grano, mundo.xz * 0.055).r;
	float ancho = texture(grano, mundo.xz * 0.0065).r;
	ALBEDO = COLOR.rgb * (0.80 + 0.18 * fino + 0.22 * ancho);
	ROUGHNESS = 0.6;
}
