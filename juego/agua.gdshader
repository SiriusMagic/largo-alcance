// Charca: agua quieta y oscura, orilla irregular y ondas mínimas.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque;

uniform sampler2D grano : repeat_enable, filter_linear_mipmap;
uniform vec3 cielo : source_color = vec3(0.6, 0.65, 0.7);
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float borde = length(p) + (texture(grano, mundo.xz * 0.021).r - 0.5) * 0.55;
	float onda = texture(grano, mundo.xz * 0.06 + TIME * vec2(0.006, 0.004)).r + texture(grano, mundo.zx * 0.11 - TIME * 0.007).r;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3((onda - 1.0) * 0.10, 1.0, (onda - 1.0) * 0.07)), 0.0)).xyz);
	ALBEDO = mix(vec3(0.20, 0.17, 0.11), vec3(0.045, 0.075, 0.075), smoothstep(0.95, 0.55, borde));
	// El cielo se refleja más cuanto más de lado se mira
	float roce = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = cielo * (0.10 + 0.62 * roce) * (0.85 + 0.3 * (onda - 1.0)) * smoothstep(1.0, 0.7, borde);
	ROUGHNESS = 0.07;
	SPECULAR = 0.7;
	ALPHA = smoothstep(0.98, 0.84, borde) * 0.93;
}
