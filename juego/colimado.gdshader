// El vidrio de un punto rojo o una holográfica. El dibujo va por dirección, no pegado al vidrio: cada punto del vidrio se enciende si por él
// pasa la línea de tiro. Así se queda sobre el blanco aunque se muevan la cabeza o el arma, y se corta en el borde de la ventana.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;

uniform vec3 rumbo = vec3(0.0, 0.0, -1.0);      // por dónde sale el tiro, visto desde la cámara
uniform vec4 color : source_color = vec4(1.0, 0.35, 0.24, 1.0);
uniform vec4 tinte : source_color = vec4(0.16, 0.24, 0.30, 0.07);
uniform int forma = 0;                          // 0 punto, 1 aro, 2 cruz, 3 galón, 4 te, 5 esquinas, 6 triángulo, 7 aro doble, 8 holográfica
uniform float enciende = 1.0;
uniform float redondo = 0.0;

const float R = 17.0;                           // medidas en píxeles de una pantalla de 1080 de alto
const float G = 1.55;

float raya(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

// Distancia al borde del trazo: negativa adentro
float dibujo(vec2 p) {
	float l = length(p);
	vec2 q = abs(p);
	float trazo = G * 0.5;
	if (forma == 1) {
		return min(abs(l - R * 0.72) - trazo, l - G * 1.1);
	} else if (forma == 2) {
		return min(raya(q, vec2(R * 0.32, 0.0), vec2(R, 0.0)), raya(q, vec2(0.0, R * 0.32), vec2(0.0, R))) - trazo;
	} else if (forma == 3) {
		return raya(vec2(q.x, p.y), vec2(0.0), vec2(0.70, -0.62) * R) - trazo * 1.25;
	} else if (forma == 4) {
		return min(min(raya(vec2(q.x, p.y), vec2(R * 0.30, 0.0), vec2(R, 0.0)), raya(p, vec2(0.0, -R * 0.30), vec2(0.0, -R))) - trazo, l - G * 0.9);
	} else if (forma == 5) {
		return min(min(raya(q, vec2(0.34, 0.80) * R, vec2(0.80) * R), raya(q, vec2(0.80, 0.34) * R, vec2(0.80) * R)) - trazo, l - G);
	} else if (forma == 6) {
		vec2 s = vec2(q.x, p.y);
		return min(min(raya(s, vec2(0.0, 0.85) * R, vec2(0.80, -0.62) * R), raya(s, vec2(0.0, -0.62) * R, vec2(0.80, -0.62) * R)) - trazo, l - G);
	} else if (forma == 7) {
		float corte = min(q.x, q.y) - R * 0.86 * 0.342;
		return min(max(abs(l - R * 0.86) - trazo, -corte), abs(l - R * 0.40) - trazo * 0.8);
	} else if (forma == 8) {
		// Aro, cuatro marcas hacia afuera y el punto
		float aro = abs(l - 20.0) - 0.9;
		float marca = min(raya(q, vec2(17.5, 0.0), vec2(25.0, 0.0)), raya(q, vec2(0.0, 17.5), vec2(0.0, 25.0))) - 0.9;
		return min(min(aro, marca), l - 1.9);
	}
	return l - G * 1.5;
}

void fragment() {
	vec2 lado = UV * 2.0 - 1.0;
	if (redondo > 0.5 && dot(lado, lado) > 1.0) {
		discard;
	}
	// Del ojo al vidrio y del ojo al blanco, los dos en el plano de la pantalla
	float escala = PROJECTION_MATRIX[1][1] * 540.0;
	vec2 p = (VERTEX.xy / -VERTEX.z - rumbo.xy / max(-rumbo.z, 0.05)) * escala;
	float pixel = 1080.0 / VIEWPORT_SIZE.y;
	float d = dibujo(p);
	float hay = (1.0 - smoothstep(-0.5 * pixel, 0.8 * pixel, d)) * enciende * step(0.0, -rumbo.z);
	float halo = 0.28 * exp(-max(d, 0.0) * 0.55) * enciende * step(0.0, -rumbo.z);
	float luz = clamp(hay + halo, 0.0, 1.0);
	ALBEDO = mix(tinte.rgb, mix(color.rgb, vec3(1.0), 0.30 * hay), luz / max(luz + tinte.a * (1.0 - luz), 0.0001));
	ALPHA = luz + tinte.a * (1.0 - luz);
}
