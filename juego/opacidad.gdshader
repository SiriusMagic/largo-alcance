shader_type canvas_item;
// Los botones a los que les bajaste la opacidad en el editor: se atenúa lo dibujado dentro de su caja.
uniform vec4 cajas[24];
uniform float opaca[24];
uniform int cuantas = 0;
varying vec2 donde;

void vertex() {
	donde = VERTEX;
}

void fragment() {
	float a = 1.0;
	for (int i = 0; i < cuantas; i++) {
		if (donde.x > cajas[i].x && donde.y > cajas[i].y && donde.x < cajas[i].z && donde.y < cajas[i].w) a = min(a, opaca[i]);
	}
	COLOR.a *= a;
}
