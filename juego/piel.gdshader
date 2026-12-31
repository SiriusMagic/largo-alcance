shader_type spatial;
// Cara y manos. La textura trae las facciones sobre un tono medio, y en alfa dónde crece la barba.
uniform sampler2D facciones : hint_default_white, filter_linear_mipmap;
uniform float con_facciones = 1.0;
uniform vec3 tono : source_color = vec3(0.54, 0.40, 0.30);
uniform vec3 pelo : source_color = vec3(0.17, 0.13, 0.10);
uniform float barba = 0.0;
uniform float sombrero = 0.0;
uniform vec4 cicatriz = vec4(-1.0);   // de dónde a dónde cruza, en la textura; negativo: no hay

void fragment() {
	vec4 f = texture(facciones, UV);
	f.rgb = pow(f.rgb, vec3(2.2));   // a mano: sin esto la cara sale blanca en el motor compatible
	vec3 c = mix(tono, tono * f.rgb * vec3(2.06, 3.82, 6.17), con_facciones);
	float g = max(0.0, f.a - 0.25) * 1.333 * con_facciones;
	c = mix(c, pelo, clamp(g * mix(0.30, 1.05, barba), 0.0, 0.92));
	if (cicatriz.x >= 0.0) {
		// Un surco claro, un poco quebrado y con el borde rojizo
		vec2 va = cicatriz.zw - cicatriz.xy;
		float t = clamp(dot(UV - cicatriz.xy, va) / dot(va, va), 0.0, 1.0);
		vec2 q = cicatriz.xy + va * t + vec2(va.y, -va.x) * 0.014 * sin(t * 9.0);
		float ancho = mix(0.0024, 0.0052, sin(t * 3.1416));
		float d = distance(UV, q);
		c = mix(c, c * vec3(0.72, 0.50, 0.46), 1.0 - smoothstep(ancho, ancho * 2.4, d));
		c = mix(c, tono * 1.10 + vec3(0.22, 0.17, 0.15), 1.0 - smoothstep(ancho * 0.6, ancho * 1.2, d));
	}
	float som = mix(COLOR.r, COLOR.b, sombrero);
	c *= mix(vec3(0.42, 0.30, 0.27), vec3(1.0), smoothstep(0.0, 0.9, som));
	ALBEDO = c;
	ROUGHNESS = mix(0.52, 0.85, g * barba);
	SPECULAR = 0.35;
	AO = mix(0.45, 1.0, som);
	AO_LIGHT_AFFECT = 0.4;
}
