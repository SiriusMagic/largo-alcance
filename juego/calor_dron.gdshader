// Lo tibio para la cámara del dron. Escribe un magenta que nada más tiene: azul / rojo es el calor, y dron.gdshader lo lee.
// Las personas van de 0,84 a 1 según el relieve; un vehículo está frío salvo el motor.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform float grado = 1.0;                // los caídos se enfrían
uniform float vehiculo = 0.0;
uniform vec3 motor = vec3(0.0);           // dónde está el motor, en el mundo

varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float relieve = mix(0.84, 1.0, clamp(dot(NORMAL, VIEW) * 0.7 + NORMAL.y * 0.3, 0.0, 1.0)) * grado;
	float chapa = mix(0.92, 0.17, smoothstep(0.7, 2.1, distance(lugar, motor))) + 0.13 * clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float calor = mix(relieve, chapa, vehiculo);
	ALBEDO = vec3(1.0, 0.0, calor);
}
