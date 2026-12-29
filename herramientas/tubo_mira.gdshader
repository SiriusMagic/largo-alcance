// Hornea la mira vista desde atrás: borde del ocular, torretas, anillas y riel. Lo usa hornear_tubo.gd, no el juego.
// Las medidas van en radios del lente. El ojo está en +Z y mira hacia -Z.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform vec2 azar = vec2(0.5);        // dónde cae la muestra dentro del píxel
uniform vec2 pupila = vec2(0.0);      // dónde cae en la pupila: desenfoca lo que está lejos del borde
uniform float medio = 2.0;            // cuántos radios entran del centro al canto
uniform float pixeles = 1400.0;
uniform vec3 tono = vec3(0.050, 0.052, 0.056);
uniform float alta = 2.55;            // hasta dónde sube la torreta de arriba
uniform float costado = 2.35;         // hasta dónde salen las de los lados
uniform float gorda = 0.86;           // radio de las torretas
uniform float borde = 1.17;           // radio de afuera del ocular
const float OJO = 13.0;

float caja(vec3 p, vec3 b, float r) {
	vec3 q = abs(p) - b + r;
	return length(max(q, vec3(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

// Cilindro sobre un eje: `a` a lo largo, `r` distancia al eje
float rodillo(float a, float r, float desde, float hasta, float radio, float b) {
	vec2 q = vec2(r - radio + b, abs(a - (desde + hasta) * 0.5) - (hasta - desde) * 0.5 + b);
	return min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - b;
}

float estrias(float ang, float cuantas) {
	return smoothstep(-0.2, 0.9, cos(ang * cuantas));
}

// x: distancia, y: material (0 cuerpo, 1 goma, 2 marca blanca, 3 riel)
vec2 escena(vec3 p) {
	vec2 m = vec2(1e5, 0.0);
	float r = length(p.xy);
	float ang = atan(p.y, p.x);
	// Ocular: un tubo hueco con el canto redondo y un cono negro por dentro
	float cuello = rodillo(p.z, r, -3.4, 0.02, borde - 0.018 * estrias(ang, 44.0) * smoothstep(-0.10, -0.35, p.z), 0.055);
	float hueco = r - (1.0 + 0.10 * smoothstep(-0.30, 0.05, p.z));
	float ocular = max(cuello, -hueco);
	m = vec2(ocular, p.z > -0.16 ? 1.0 : 0.0);
	// Cuerpo de la mira y silla de las torretas
	float tubo = rodillo(p.z, r, -26.0, -3.0, 0.80, 0.05);
	float silla = caja(p - vec3(0.0, 0.0, -8.0), vec3(1.02, 1.02, 1.25), 0.30);
	float campana = rodillo(p.z, r, -28.0, -18.0, 1.45, 0.10);
	float d = min(min(tubo, silla), campana);
	if (d < m.x) { m = vec2(d, 0.0); }
	// Torreta de arriba: base, tambor estriado y tapa
	vec3 t = p - vec3(0.0, 0.0, -8.0);
	float rt = length(t.xz);
	float at = atan(t.x, t.z);
	float tambor = rodillo(t.y, rt, 1.12, alta, gorda - 0.045 * estrias(at, 26.0) * smoothstep(1.55, 1.62, t.y), 0.07);
	float pie = rodillo(t.y, rt, 0.7, 1.20, gorda + 0.10, 0.05);
	d = min(tambor, pie);
	if (d < m.x) {
		bool marca = tambor < pie && t.y > 1.24 && t.y < (cos(at * 40.0) > 0.0 && cos(at * 8.0) > 0.7 ? 1.50 : 1.38) && cos(at * 40.0) > 0.80;
		m = vec2(d, marca ? 2.0 : 0.0);
	}
	// A la derecha la deriva, con tapa; a la izquierda el paralaje
	float rl = length(t.yz);
	float al = atan(t.y, t.z);
	float der = rodillo(t.x, rl, 0.8, costado, gorda * 0.90 - 0.040 * estrias(al, 24.0) * smoothstep(1.35, 1.42, t.x), 0.07);
	float izq = rodillo(-t.x, rl, 0.8, costado * 0.93, gorda - 0.050 * estrias(al, 20.0) * smoothstep(1.30, 1.37, -t.x), 0.08);
	d = min(der, izq);
	if (d < m.x) {
		bool marca = izq < der && -t.x > 1.10 && -t.x < 1.24 && cos(al * 30.0) > 0.80;
		m = vec2(d, marca ? 2.0 : 0.0);
	}
	// Dos anillas con sus tornillos
	for (int k = 0; k < 2; k++) {
		vec3 q = p - vec3(0.0, 0.0, k == 0 ? -5.0 : -14.0);
		float aro = rodillo(q.z, length(q.xy), -0.42, 0.42, 1.02, 0.06);
		aro = min(aro, caja(q - vec3(0.0, -1.10, 0.0), vec3(0.78, 0.55, 0.42), 0.08));
		aro = min(aro, caja(vec3(abs(q.x), q.yz) - vec3(1.12, 0.0, 0.0), vec3(0.20, 0.20, 0.40), 0.06));
		if (aro < m.x) { m = vec2(aro, 0.0); }
	}
	// Riel con ranuras, y el cajón del rifle debajo
	vec3 q = p - vec3(0.0, -1.78, -15.0);
	float riel = caja(q, vec3(0.62, 0.20, 13.0), 0.04);
	riel = max(riel, -caja(vec3(q.x, q.y - 0.16, mod(q.z, 0.86) - 0.43), vec3(2.0, 0.13, 0.20), 0.02));
	if (riel < m.x) { m = vec2(riel, 3.0); }
	vec3 c = p - vec3(0.0, -3.40, -15.5);
	float cajon = caja(c, vec3(1.15, 1.45, 13.0), 0.55);
	if (cajon < m.x) { m = vec2(cajon, 4.0); }
	// Manija del cerrojo, a la derecha
	vec3 a = p - vec3(0.95, -2.15, -4.2);
	vec3 b = vec3(1.15, -0.42, 0.35);
	float h = clamp(dot(a, b) / dot(b, b), 0.0, 1.0);
	float mango = min(length(a - b * h) - 0.11, length(a - b * 1.12) - 0.25);
	if (mango < m.x) { m = vec2(mango, 3.0); }
	return m;
}

vec3 cielo(vec3 d) {
	// Nublado: claro arriba, con una zona más viva hacia la izquierda, y suelo ocre
	float y = d.y * 0.5 + 0.5;
	vec3 c = mix(vec3(0.20, 0.17, 0.13), vec3(0.80, 0.86, 0.95), smoothstep(0.30, 0.75, y));
	return c + vec3(1.0, 0.96, 0.88) * 1.5 * pow(max(dot(d, normalize(vec3(-0.45, 0.80, 0.42))), 0.0), 18.0);
}

void fragment() {
	vec2 uv = (floor(UV * pixeles) + azar) / pixeles;
	vec2 s = (uv - 0.5) * 2.0 * medio * vec2(1.0, -1.0);
	vec3 ro = vec3(pupila, OJO);
	vec3 rd = normalize(vec3(s, 0.0) - ro);
	vec4 sale = vec4(0.0);
	if (dot(s, s) > 0.93) {
		float t = OJO - 1.0;
		vec2 h = vec2(1.0, 0.0);
		for (int i = 0; i < 170; i++) {
			h = escena(ro + rd * t);
			if (h.x < 0.0012 * t * 0.3 || t > 48.0) { break; }
			t += h.x * 0.72;
		}
		if (t < 48.0) {
			vec3 p = ro + rd * t;
			vec2 e = vec2(0.004, 0.0);
			vec3 n = normalize(vec3(escena(p + e.xyy).x - escena(p - e.xyy).x, escena(p + e.yxy).x - escena(p - e.yxy).x, escena(p + e.yyx).x - escena(p - e.yyx).x));
			float oc = 0.0;
			float peso = 1.0;
			for (int i = 1; i < 6; i++) {
				float l = 0.09 * float(i) * float(i) * 0.6;
				oc += (l - escena(p + n * l).x) * peso;
				peso *= 0.62;
			}
			oc = clamp(1.0 - 0.95 * oc, 0.0, 1.0);
			vec3 base = tono;
			float brillo = 0.55;
			float suave = 0.35;
			if (h.y == 1.0) { base = vec3(0.022, 0.022, 0.024); brillo = 0.30; }
			if (h.y == 2.0) { base = vec3(0.62); brillo = 0.1; }
			if (h.y == 3.0) { base = vec3(0.036, 0.037, 0.040); brillo = 0.45; }
			if (h.y == 4.0) { base = vec3(0.060, 0.066, 0.046); brillo = 0.22; }
			// Grano del anodizado
			float g = fract(sin(dot(floor(p * 70.0), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
			base *= 0.90 + 0.20 * g;
			vec3 luz = cielo(n) * 0.85 + vec3(0.10);
			vec3 r = reflect(rd, n);
			float f = pow(1.0 - max(dot(-rd, n), 0.0), 4.0);
			vec3 col = base * luz * oc * 1.7 + mix(cielo(r), cielo(normalize(r + n)), suave) * (0.055 + 0.42 * f) * brillo * oc;
			// Por dentro del ocular casi no entra luz
			float radio = length(p.xy);
			if (radio < 1.09 && p.z < 0.03 && p.z > -3.4) { col *= smoothstep(1.0, 1.10, radio) * 0.7 + 0.10; }
			sale = vec4(pow(col, vec3(1.0 / 2.2)), 1.0);
		}
	}
	COLOR = sale;
}
