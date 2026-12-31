shader_type spatial;
// Cara y manos. La textura trae las facciones sobre un tono medio, y en alfa dónde crece la barba.
uniform sampler2D facciones : hint_default_white, filter_linear_mipmap;
uniform float con_facciones = 1.0;
uniform vec3 tono : source_color = vec3(0.54, 0.40, 0.30);
uniform vec3 pelo : source_color = vec3(0.17, 0.13, 0.10);
uniform float barba = 0.0;
uniform float sombrero = 0.0;
uniform float edad = 0.0;             // 0: como siempre; 1: arrugas, ojeras y pómulos marcados
uniform vec4 cicatriz = vec4(-1.0);   // de dónde a dónde cruza, en la textura; negativo: no hay

float surco(vec2 p, vec2 a, vec2 b, float arco, float ancho) {
	vec2 va = b - a;
	float t = clamp(dot(p - a, va) / dot(va, va), 0.0, 1.0);
	vec2 q = a + va * t + vec2(-va.y, va.x) * arco * sin(t * 3.1416);
	return (1.0 - smoothstep(0.0, ancho, distance(p, q))) * sin(clamp(t, 0.03, 0.97) * 3.1416);
}

void fragment() {
	vec4 f = texture(facciones, UV);
	if (edad > 0.0) {
		// Lo que la textura apenas insinúa (frente, entrecejo, patas de gallo), más hondo
		vec3 media = textureLod(facciones, UV, 4.0).rgb;
		f.rgb = clamp(f.rgb + (f.rgb - media) * 1.5 * edad, 0.0, 1.0);
		vec2 u = vec2(abs(UV.x - 0.5), UV.y);
		float s = surco(u, vec2(0.026, 0.425), vec2(0.058, 0.512), 0.10, 0.0085) * 0.62;         // de la nariz a la boca
		s += surco(u, vec2(0.020, 0.337), vec2(0.070, 0.352), 0.22, 0.0070) * 0.55;                // la bolsa del ojo
		s += surco(u, vec2(0.024, 0.352), vec2(0.075, 0.385), 0.12, 0.0120) * 0.30;
		s += surco(u, vec2(0.009, 0.245), vec2(0.010, 0.290), 0.05, 0.0045) * 0.65;                // entrecejo
		s += surco(u, vec2(-0.02, 0.205), vec2(0.085, 0.212), -0.05, 0.0042) * 0.42;               // frente
		s += surco(u, vec2(-0.02, 0.180), vec2(0.080, 0.188), -0.05, 0.0042) * 0.36;
		s += surco(u, vec2(0.105, 0.385), vec2(0.085, 0.490), -0.08, 0.0260) * 0.22;               // la mejilla hundida
		float poro = fract(sin(dot(floor(UV * 900.0), vec2(12.9898, 78.233))) * 43758.5453);
		f.rgb *= (1.0 - clamp(s, 0.0, 0.75) * edad) * (1.0 + (poro - 0.5) * 0.05 * edad);
	}
	f.rgb = pow(f.rgb, vec3(2.2));   // a mano: sin esto la cara sale blanca en el motor compatible
	vec3 c = mix(tono, tono * f.rgb * vec3(2.06, 3.82, 6.17), con_facciones);
	float g = max(0.0, f.a - 0.25) * 1.333 * con_facciones;
	c = mix(c, pelo, clamp(g * mix(0.30, 1.05, barba), 0.0, 0.92));
	if (cicatriz.x >= 0.0) {
		// Un surco claro, un poco quebrado y con el borde rojizo
		vec2 va = cicatriz.zw - cicatriz.xy;
		float t = clamp(dot(UV - cicatriz.xy, va) / dot(va, va), 0.0, 1.0);
		vec2 q = cicatriz.xy + va * t + vec2(va.y, -va.x) * 0.014 * sin(t * 9.0);
		float ancho = mix(0.0018, 0.0046, sin(t * 3.1416));
		float d = distance(UV, q);
		c = mix(c, c * vec3(0.46, 0.32, 0.30), 1.0 - smoothstep(ancho * 1.1, ancho * 2.8, d));
		c = mix(c, tono * 1.25 + vec3(0.26, 0.21, 0.19), 1.0 - smoothstep(ancho * 0.7, ancho * 1.15, d));
	}
	float som = mix(COLOR.r, COLOR.b, sombrero);
	c *= mix(vec3(0.42, 0.30, 0.27), vec3(1.0), smoothstep(0.0, 0.9, som));
	ALBEDO = c;
	ROUGHNESS = mix(0.52, 0.85, g * barba);
	SPECULAR = 0.35;
	AO = mix(0.45, 1.0, som);
	AO_LIGHT_AFFECT = 0.4;
}
