shader_type spatial;
// Lo que delata a alguien a dos kilómetros: el destello de su lente o el polvo que levanta su tiro. Mide lo que mide,
// pero en la pantalla nunca baja de `minimo` píxeles, a simple vista o por la mira: así no parpadea ni se pierde.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform float metros = 1.0;
uniform float minimo = 4.0;       // píxeles de alto
uniform float fuerza = 0.0;       // 0 a 1
uniform float edad = 0.0;         // del polvo, 0 a 1
uniform bool de_polvo = false;
uniform vec3 tinte : source_color = vec3(1.0, 0.97, 0.88);

void vertex() {
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float por_metro = abs(PROJECTION_MATRIX[1][1]) * 0.5 * VIEWPORT_SIZE.y / max(-c.z, 0.1);
	float lado = max(metros, minimo / por_metro);
	c.xy += VERTEX.xy * lado;
	c.y += de_polvo ? lado * 0.34 : 0.0;
	POSITION = PROJECTION_MATRIX * c;
}

float nube(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.99, 78.23)), dot(i + vec2(1.0, 0.0), vec2(12.99, 78.23)), dot(i + vec2(0.0, 1.0), vec2(12.99, 78.23)), dot(i + vec2(1.0, 1.0), vec2(12.99, 78.23)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (de_polvo) {
		float borde = nube(p * 2.6 + vec2(edad * 1.4, edad * 2.0)) * 0.55 + nube(p * 6.0 - vec2(0.0, edad * 3.0)) * 0.25;
		ALPHA = clamp((1.0 - r) * 1.7 - borde * (0.45 + edad * 0.9) + 0.12, 0.0, 1.0) * fuerza;
		ALBEDO = tinte * (0.90 + 0.14 * nube(p * 3.0));
	} else {
		float punta = max(exp(-abs(p.x) * 16.0) * exp(-abs(p.y) * 2.6), exp(-abs(p.y) * 16.0) * exp(-abs(p.x) * 2.6));
		ALPHA = clamp(exp(-r * r * 9.0) * 1.5 + punta * 0.9, 0.0, 1.0) * smoothstep(1.0, 0.80, r) * fuerza;
		ALBEDO = mix(tinte, vec3(1.0), exp(-r * r * 20.0));
	}
}
