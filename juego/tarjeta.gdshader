// Una planta lejana: la foto mira siempre a la cámara y se encoge a nada cuando la de verdad está a la vista.
// Va en dos piezas, copa y tronco, cada una del ancho justo: así el teléfono no pinta aire transparente.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D fotos : source_color, filter_linear_mipmap, repeat_disable;
uniform float desde = 120.0;         // metros: más cerca que esto se ve el árbol entero
uniform float desde_matas = 60.0;
uniform float hasta = 5000.0;        // en la selva, más allá todo es bruma
uniform float hasta_matas = 260.0;   // el matorral se pierde en el color del suelo
varying flat float tono;
varying flat float corte;
varying flat float nitida;

// Dónde hay algo en cada foto, de 0 a 1: copa (izquierda, derecha, arriba, abajo) y tronco (izquierda, derecha).
// El orden es el de Tarjetas.CUALES. Si cambian las fotos, hay que volver a medirlo.
const vec4 COPA[8] = {vec4(0.22, 0.77, 0.125, 0.5625), vec4(0.10, 0.97, 0.125, 0.5625), vec4(0.10, 0.97, 0.062, 0.625), vec4(0.13, 0.615, 0.062, 0.3125),
	vec4(0.08, 0.875, 0.125, 0.4375), vec4(0.12, 0.90, 0.125, 0.4375), vec4(0.265, 0.935, 0.125, 0.4375), vec4(0.09, 0.86, 0.125, 0.50)};
const vec2 TRONCO[8] = {vec2(0.065, 0.93), vec2(0.385, 0.645), vec2(0.425, 0.615), vec2(0.05, 0.98), vec2(0.37, 0.67), vec2(0.375, 0.68), vec2(0.48, 0.60), vec2(0.05, 0.885)};

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	vec3 hacia = CAMERA_POSITION_WORLD - raiz;
	float d = length(hacia);
	int cual = int(INSTANCE_CUSTOM.x + 0.5);
	bool mata = INSTANCE_CUSTOM.y > 0.5;
	hacia = normalize(vec3(hacia.x, 0.0, hacia.z) + vec3(0.0001, 0.0, 0.0));
	vec3 lado = vec3(hacia.z, 0.0, -hacia.x);
	float ancho = length(MODEL_MATRIX[0].xyz);
	float alto = length(MODEL_MATRIX[1].xyz);
	// UV.y: 0 y 1 son la copa, 2 y 3 el tronco
	vec4 c = COPA[cual];
	vec2 t = TRONCO[cual];
	vec2 q = UV.y < 1.5 ? vec2(mix(c.x, c.y, UV.x), mix(c.z, c.w, UV.y)) : vec2(mix(t.x, t.y, UV.x), mix(c.w, 1.0, UV.y - 2.0));
	UV = (vec2(float(cual % 4), float(cual / 4)) + clamp(q, 0.004, 0.996)) * vec2(0.25, 0.5);
	float x = (INSTANCE_CUSTOM.z > 0.5 ? 0.5 - q.x : q.x - 0.5);
	float y = 1.0 - q.y;
	float vale = mata ? step(desde_matas, d) * (1.0 - smoothstep(hasta_matas * 0.75, hasta_matas, d)) : step(desde, d) * step(d, hasta);
	VERTEX = raiz + (lado * x * ancho * 1.16 + vec3(0.0, (y * 1.16 - 0.03) * alto, 0.0)) * vale;
	// Redonda para la luz: los lados miran a los lados
	NORMAL = normalize(lado * x * 1.5 + hacia * 0.5 + vec3(0.0, 0.55 + y * 0.4, 0.0));
	tono = INSTANCE_CUSTOM.w;
	// Las del valle tienen la copa rala: se leen más nítidas para que no se vuelvan una mancha
	bool rala = cual > 0 && cual < 4;
	nitida = rala ? -1.1 : -0.3;
	// Al achicarse, la copa se borraría: el corte baja según cuánto se achicó
	float pixeles = VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) * alto / max(d, 1.0);
	corte = 0.5 / (1.0 + (rala ? 0.10 : 0.26) * max(0.0, log2(440.0 / max(pixeles, 1.0))));
}

void fragment() {
	vec4 f = texture(fotos, UV, nitida);
	if (f.a < corte) {
		discard;
	}
	ALBEDO = f.rgb * tono;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.8;
}
