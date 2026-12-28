// Desenfoque de la mira cuando la rueda de paralaje no coincide con la distancia.
shader_type canvas_item;

uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform float radio = 0.0;

void fragment() {
	vec2 paso = SCREEN_PIXEL_SIZE * radio;
	vec3 suma = texture(pantalla, SCREEN_UV).rgb * 2.0;
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 1.0472;
		vec2 d = vec2(cos(a), sin(a));
		suma += texture(pantalla, SCREEN_UV + d * paso).rgb;
		suma += texture(pantalla, SCREEN_UV + vec2(-d.y, d.x) * paso * 0.5).rgb;
	}
	COLOR = vec4(suma / 14.0, 1.0);
}
