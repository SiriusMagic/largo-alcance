// Sombra pintada: una mancha con borde difuso. Cuesta casi nada en el teléfono.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float fuerza = 0.42;   // con el cielo cubierto se baja, porque la luz llega de todos lados
uniform vec3 tinte = vec3(0.16, 0.075, 0.03);   // en la nieve, azul

void vertex() {
	// Se acerca un pelo a la cámara para no pelear con el suelo
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.9975, 1.0);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = tinte;
	ALPHA = fuerza * smoothstep(1.0, 0.15, r);
}
