// Pasto: la raíz no se mueve, la punta (UV.x = 1) se dobla con ráfagas que cruzan el terreno como olas.
// Cada mechón saca de su sitio su alto, su tono y un poco de desfase. Todo se calcula por vértice.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform vec3 seco = vec3(0.45, 0.40, 0.19);
uniform vec3 verde = vec3(0.26, 0.31, 0.12);
uniform vec3 arena = vec3(0.72, 0.60, 0.44);      // el suelo pelado
uniform vec3 pasto = vec3(0.40, 0.43, 0.24);      // el suelo con pasto
uniform sampler2D grano : repeat_enable, filter_linear;   // el mismo que pinta el terreno
uniform vec2 viento = vec2(0.0);
uniform int nivel = 1;            // 0 quieto; 1 una ola; 2 ola, ráfaga rápida y se aplasta al pisarlo
uniform float lejos = 75.0;       // a esta distancia ya se encogió del todo
uniform vec4 pisada = vec4(0.0);  // dónde estás y qué radio aplastas
uniform float despeje = 0.0;      // con el ojo en la mira, la que está más cerca que esto no estorba
varying vec3 tinte;

float azar(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	float a = azar(raiz.xz);
	float b = fract(a * 57.31);
	float d = distance(raiz.xz, CAMERA_POSITION_WORLD.xz);
	float queda = 1.0 - smoothstep(lejos * 0.72, lejos, d);
	// Las que sobran de lejos (INSTANCE_CUSTOM.x = 1) se van antes, y las otras se ensanchan
	float ralo = smoothstep(30.0, 42.0, d);
	queda *= 1.0 - INSTANCE_CUSTOM.x * ralo;
	float h = UV.x;
	float talla = length(MODEL_MATRIX[1].xyz);
	VERTEX.xz = raiz.xz + (VERTEX.xz - raiz.xz) * (1.0 + 0.35 * ralo) * queda;
	VERTEX.y = raiz.y + (VERTEX.y - raiz.y) * (0.75 + 0.5 * a) * queda;
	float racha = 0.0;
	if (nivel > 0) {
		float fuerza = clamp(length(viento) * 0.030, 0.03, 0.36);
		vec2 rumbo = viento / max(length(viento), 0.01);
		float fase = -dot(raiz.xz, rumbo) * 0.35 + a * 1.3;
		racha = sin(TIME * 1.4 + fase);
		if (nivel > 1) {
			racha = racha * 0.7 + sin(TIME * 3.1 + fase * 1.7) * 0.3;
		}
		float dobla = h * h * fuerza * (0.75 + 0.95 * racha) * talla * queda * 2.4;
		VERTEX.xz += rumbo * dobla;
		VERTEX.y -= abs(dobla) * 0.30;
		if (nivel > 1 && pisada.w > 0.0) {
			vec2 fuera = raiz.xz - pisada.xz;
			float cuanto = 1.0 - smoothstep(pisada.w * 0.55, pisada.w, length(fuera));
			VERTEX.xz += normalize(fuera + vec2(0.001)) * h * cuanto * talla * 0.55;
			VERTEX.y = mix(VERTEX.y, raiz.y + 0.05 * h, cuanto * 0.80);
		}
	}
	if (PROJECTION_MATRIX[1][1] > 6.0 && distance(raiz, CAMERA_POSITION_WORLD) < despeje) {
		VERTEX = raiz;
	}
	NORMAL = normalize(NORMAL + vec3(0.0, 1.2, 0.0));
	// Al pie, el color del suelo que tiene debajo; arriba, el suyo. Donde se acaba, todo es suelo
	float fino = textureLod(grano, raiz.xz * 0.055, 0.0).r;
	float ancho = textureLod(grano, raiz.xz * 0.0065, 0.0).r;
	vec3 suelo = mix(arena * (0.80 + 0.18 * fino + 0.22 * ancho), pasto * (0.70 + 0.55 * fino), smoothstep(0.30, 0.60, ancho * 0.75 + fino * 0.25) * 0.8);
	vec3 tono = mix(verde, seco, smoothstep(0.25, 0.85, b * 0.6 + (1.0 - ancho) * 0.4)) * (0.80 + 0.45 * a);
	float propio = (0.45 + 0.55 * h) * (1.0 - 0.75 * smoothstep(lejos * 0.45, lejos * 0.95, d));
	tinte = mix(suelo * (0.62 + 0.38 * smoothstep(8.0, 45.0, d)), tono, propio) * (1.0 + 0.20 * racha * h);
}

void fragment() {
	ALBEDO = tinte;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.8;
}
