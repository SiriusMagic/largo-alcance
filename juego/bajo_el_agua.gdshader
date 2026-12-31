// Bajo el agua: tinte turbio, vetas de luz y bordes oscuros. Al salir, el agua que corre por los ojos. No lee la pantalla: cuesta poco.
shader_type canvas_item;

uniform float abajo = 0.0;
uniform float moja = 0.0;
uniform float ahogo = 0.0;      // sin aire, los bordes se cierran
uniform float aspecto = 1.7778;
uniform float instante = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspecto, 1.0);
	float r = length(p);
	float veta = sin(p.x * 9.0 + instante * 0.9 + 2.2 * sin(p.y * 4.0 + instante * 0.6)) * sin(p.x * 5.0 - instante * 0.7 + 1.7 * sin(p.y * 6.0 - instante * 0.4));
	float arriba = smoothstep(0.55, -0.5, p.y);
	vec3 color = mix(vec3(0.018, 0.045, 0.038), vec3(0.10, 0.17, 0.13), max(veta, 0.0) * 0.35 * arriba);
	float borde = smoothstep(mix(0.42, 0.10, ahogo), mix(1.05, 0.62, ahogo), r);
	float a = abajo * clamp(0.16 + 0.10 * max(veta, 0.0) * arriba + 0.72 * borde, 0.0, 0.97);
	// Las gotas que bajan
	float hilo = smoothstep(0.55, 1.0, sin(p.x * 23.0 + 3.0 * sin(p.x * 7.0)) * 0.5 + 0.5) * smoothstep(0.0, 0.5, sin(p.y * 5.0 - instante * 5.0 + p.x * 17.0) * 0.5 + 0.5);
	float sale = moja * (0.22 + 0.30 * hilo);
	color = mix(color, vec3(0.42, 0.50, 0.50), step(abajo, 0.5) * hilo * 0.5);
	COLOR = vec4(color, max(a, sale * (1.0 - abajo)));
}
