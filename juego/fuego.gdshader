// Llama de la fogata: ruido que sube, más angosta arriba, de amarillo a rojo.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float fuerza = 1.0;
uniform float desfase = 0.0;

float azar(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	// Siempre de cara a la cámara, pero sin acostarse
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	mat4 m = mat4(vec4(lado * length(MODEL_MATRIX[0].xyz), 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(cross(lado, vec3(0.0, 1.0, 0.0)), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float t = TIME * 1.5 + desfase;
	float n = ruido(vec2(p.x * 5.0 + desfase, p.y * 3.2 - t * 1.9)) * 0.62 + ruido(vec2(p.x * 11.0 - desfase, p.y * 7.0 - t * 3.1)) * 0.38;
	p.x += (n - 0.5) * 0.30 * p.y;
	float ancho = mix(0.34, 0.02, pow(p.y, 0.85)) * smoothstep(-0.02, 0.10, p.y);
	float forma = smoothstep(ancho, ancho * 0.25, abs(p.x)) * smoothstep(1.0, 0.45, p.y + (0.62 - n) * 0.9);
	float calor = clamp(forma * (1.35 - p.y * 0.8), 0.0, 1.0);
	vec3 color = mix(vec3(0.75, 0.10, 0.02), vec3(1.0, 0.48, 0.10), smoothstep(0.10, 0.55, calor));
	color = mix(color, vec3(1.0, 0.86, 0.48), smoothstep(0.55, 1.0, calor));
	ALBEDO = color * calor * fuerza;
}
