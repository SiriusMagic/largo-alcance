shader_type spatial;
// La foto de papel: en blanco y negro, con borde y dobleces. Queda quieta bajo la piedra (UV 0,0) y la esquina de enfrente se levanta
// con el mismo viento que mueve el pasto. La fase viene sumada desde afuera: si cambia el viento, no salta.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D foto : source_color, hint_default_white, filter_linear_mipmap;
uniform float fase = 0.0;
uniform float fuerza = 0.0;       // 0 a 1
uniform float talla = 0.2;        // ancho del papel, en metros

void vertex() {
	float suelta = smoothstep(0.55, 1.75, UV.x + UV.y);
	float bate = 0.62 + 0.38 * sin(fase + UV.x * 2.6 - UV.y * 1.9);
	bate += 0.16 * sin(fase * 2.7 + UV.y * 5.0);
	// Siempre hacia arriba, nunca por debajo de como quedó
	float sube = suelta * (0.05 + fuerza * max(bate, 0.0)) * talla * 0.55;
	VERTEX.y += sube;
	VERTEX.xz -= normalize(vec2(1.0, 1.3)) * sube * suelta * 0.45;
	NORMAL = normalize(vec3(sube * 6.0, 1.0, sube * 6.0));
}

void fragment() {
	vec2 u = UV;
	vec2 b = min(u, 1.0 - u);
	float margen = smoothstep(0.034, 0.040, b.x) * smoothstep(0.026, 0.031, b.y);
	vec3 c = texture(foto, (u - vec2(0.037, 0.028)) / vec2(0.926, 0.944)).rgb;
	float g = dot(c, vec3(0.30, 0.59, 0.11));
	g = clamp((g - 0.015) * 1.30, 0.0, 1.0);
	g = pow(g, 0.66);
	float ruido = fract(sin(dot(floor(u * vec2(240.0, 320.0)), vec2(12.9898, 78.233))) * 43758.5453);
	g = g * 0.86 + 0.05 + (ruido - 0.5) * 0.035;
	// Dos dobleces: por ahí se peló la tinta
	float d = min(abs(u.x - 0.5 - 0.004 * sin(u.y * 22.0)), abs(u.y - 0.555 - 0.004 * sin(u.x * 17.0)) * 1.33);
	g = mix(g, 0.90, (1.0 - smoothstep(0.0012, 0.0045, d)) * 0.62);
	g *= 1.0 - 0.16 * (1.0 - smoothstep(0.004, 0.022, d));
	vec3 papel = vec3(0.86, 0.84, 0.79) * (0.97 + 0.05 * ruido);
	vec3 tinta = vec3(g) * vec3(1.0, 0.985, 0.955);
	ALBEDO = mix(papel, tinta, margen);
	if (!FRONT_FACING) {
		ALBEDO = papel * 0.94;
		NORMAL = -NORMAL;
	}
	ALBEDO = pow(ALBEDO, vec3(1.9));
	ROUGHNESS = 0.9;
}
