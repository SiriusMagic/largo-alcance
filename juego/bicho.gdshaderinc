// Cómo se mueve un animal de cuatro patas, sin huesos. Cada copia lleva en INSTANCE_CUSTOM:
//   x: en qué punto del paso va; y: cuánto abre las patas; z: cabeza (1 pastando, -0,4 alerta); w: semilla.
// En la malla, UV.x dice qué parte es (1 a 4 una pata, 10 a 11 el cuello y la cabeza) y UV2 el punto donde gira (alto, fondo).

vec3 girar(vec3 p, vec2 eje, float a) {
	float c = cos(a);
	float s = sin(a);
	vec2 q = p.yz - eje;
	return vec3(p.x, eje + vec2(q.x * c - q.y * s, q.x * s + q.y * c));
}

vec3 mover_bicho(vec3 p, vec2 parte, vec2 eje, vec4 dato, float t) {
	if (parte.x > 9.5) {
		float mira = sin(t * 0.7 + dato.w * 40.0) * 0.10;
		p = girar(p, eje, -(parte.x - 10.0) * (dato.z * 1.15 + mira * (1.0 - abs(dato.z))));
	} else if (parte.x > 0.5) {
		// En diagonal: la 1 con la 4 y la 2 con la 3
		float pasa = (parte.x > 1.5 && parte.x < 3.5) ? 3.14159 : 0.0;
		p = girar(p, eje, sin(dato.x + pasa) * dato.y * 0.55);
	}
	p.y += abs(sin(dato.x)) * dato.y * 0.045;
	return p;
}
