// Cámara corporal en BAJA: solo las esquinas oscuras, sin copiar la pantalla.
shader_type canvas_item;

uniform float aspecto = 1.7778;
uniform float cuanto = 1.0;

void fragment() {
	vec2 forma = vec2(aspecto, 1.0);
	float r = length((UV - 0.5) * forma) / (length(forma) * 0.5);
	COLOR = vec4(0.0, 0.0, 0.0, 0.78 * smoothstep(0.42, 1.06, r) * cuanto);
}
