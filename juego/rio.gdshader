// El río: agua turbia que corre, más clara en la orilla, con el cielo reflejado de lado.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform sampler2D grano : repeat_enable, filter_linear_mipmap;
uniform vec3 cielo : source_color = vec3(0.6, 0.65, 0.7);
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float medio = 1.0 - abs(UV.x - 0.5) * 2.0;
	float onda = texture(grano, mundo.xz * vec2(0.07, 0.03) + vec2(0.0, TIME * 0.022)).r + texture(grano, mundo.zx * vec2(0.05, 0.12) + vec2(TIME * 0.030, 0.0)).r;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3((onda - 1.0) * 0.16, 1.0, (onda - 1.0) * 0.12)), 0.0)).xyz);
	ALBEDO = mix(vec3(0.25, 0.19, 0.105), vec3(0.135, 0.120, 0.070), smoothstep(0.3, 0.9, medio));
	float roce = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = cielo * (0.07 + 0.50 * roce) * (0.8 + 0.4 * (onda - 1.0));
	ROUGHNESS = 0.10;
	SPECULAR = 0.6;
	ALPHA = 0.93;
}
