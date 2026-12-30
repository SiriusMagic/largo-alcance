shader_type canvas_item;
// La opacidad de los botones, la de cada uno y la general: se atenúa todo lo dibujado dentro de su caja.
// Va por vértice: cada trazo de un botón cae entero dentro de su caja.
uniform vec4 cajas[48];
uniform float opaca[48];
uniform int cuantas = 0;
varying float queda;

void vertex() {
	queda = 1.0;
	for (int i = 0; i < cuantas; i++) {
		if (VERTEX.x > cajas[i].x && VERTEX.y > cajas[i].y && VERTEX.x < cajas[i].z && VERTEX.y < cajas[i].w) {
			queda = min(queda, opaca[i]);
		}
	}
}

void fragment() {
	COLOR.a *= queda;
}
