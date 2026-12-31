// El vidrio esmerilado de la casa: de noche deja pasar el resplandor y apenas la sombra de quien está cerca.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float velo = 0.84;       // cuánto tapa
uniform vec3 tibio : source_color = vec3(0.86, 0.66, 0.38);
uniform float luz = 1.0;
varying vec3 lugar;

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	float pliegue = 0.5 + 0.5 * sin(lugar.x * 31.0 + 0.8 * sin(lugar.x * 11.0));
	float alto = smoothstep(-1.3, 1.2, lugar.y);
	vec3 color = tibio * (0.34 + 0.30 * alto + 0.10 * pliegue) * luz;
	ALBEDO = mix(vec3(dot(color, vec3(0.3, 0.6, 0.1))) * 0.5, color, step(0.5, velo));
	ALPHA = velo + 0.05 * pliegue * step(0.5, velo);
}
