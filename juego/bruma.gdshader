// Polvo, humo y vaho: una mancha que siempre mira a la cámara. Las partículas que todavía no salen miden cero y no se dibujan; con el
// material de siempre se veían como un círculo negro en el sitio de donde salen.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D mancha : source_color, repeat_disable;
uniform float con_tamano = 0.0;            // 1: cada una con su tamaño; 0: todas de un metro

void vertex() {
	float mide = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= mide < 0.001 ? 0.0 : mix(1.0, mide, con_tamano);
}

void fragment() {
	vec4 c = texture(mancha, UV) * COLOR;
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
