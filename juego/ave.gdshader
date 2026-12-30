// Una bandada entera en una llamada de dibujo. El teléfono no calcula nada por ave: posada, despegue, vuelo y aleteo salen de aquí.
// INSTANCE_CUSTOM: x fase, y a qué altura vuela, z radio del círculo, w semilla.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform float vuelo = -1.0;        // segundos desde que despegó; menos de 0, posada
uniform bool siempre = false;      // las que nunca bajan
uniform vec3 nido = vec3(0.0);
uniform float gira = 0.62;         // vueltas: radianes por segundo
uniform float aletea = 17.0;
uniform float ala = 0.75;          // cuánto suben y bajan las alas
uniform bool en_rama = false;      // las del suelo picotean, las de la copa no
uniform float aparece = 1.0;
uniform float dia = 1.0;           // de noche no brillan
uniform bool dos_colores = false;  // la mitad de la bandada cambia el rojo por el azul

void vertex() {
	vec3 sitio = MODEL_MATRIX[3].xyz;
	vec3 l = VERTEX - sitio;
	float fase = INSTANCE_CUSTOM.x;
	float t = siempre ? TIME : vuelo;
	float lado = abs(l.x);
	float rumbo = fase;
	vec3 p = sitio;
	float talla = aparece;
	if (siempre || vuelo >= 0.0) {
		float g = fase + t * gira;
		float r = INSTANCE_CUSTOM.z;
		vec3 deriva = siempre ? vec3(0.0) : vec3(3.2, 0.0, -2.4);
		vec3 meta = (siempre ? sitio : nido) + vec3(cos(g) * r, INSTANCE_CUSTOM.y + sin(t * 0.4 + fase) * 1.5, sin(g) * r * 0.8) + deriva * t;
		float sube = siempre ? 1.0 : smoothstep(0.0, 4.0, t);
		vec3 va = vec3(-sin(g) * r * gira, 0.0, cos(g) * r * 0.8 * gira) + deriva;
		va = mix(normalize(meta - sitio + vec3(0.001)), normalize(va), sube);
		p = mix(sitio, meta, sube);
		rumbo = atan(-va.x, -va.z);
		// Aletea más fuerte al subir y luego planea a ratos
		float fuerza = ala * mix(1.0, 0.35 + 0.65 * smoothstep(-0.3, 0.3, sin(t * 0.9 + fase * 3.0)), sube);
		float bate = sin(t * aletea + fase * 9.0) * fuerza;
		l.y += lado * bate;
		l.x *= 1.0 - 0.22 * abs(bate);
		// Se ladea hacia adentro del círculo
		l.y += l.x * 0.28 * sube;
		talla *= siempre ? 1.0 : 1.0 - smoothstep(22.0, 26.0, t);
	} else {
		// Alas plegadas; de vez en cuando gira y picotea
		l.x *= 0.30;
		l.y -= lado * 0.10;
		l.z += lado * 0.22;
		rumbo += floor(TIME * 0.45 + fase * 3.0) * 1.7;
		if (!en_rama && l.z < -0.12) {
			l.y -= 0.09 * step(0.55, sin(TIME * 3.4 + fase * 7.0));
		}
	}
	float c = cos(rumbo);
	float s = sin(rumbo);
	VERTEX = p + vec3(l.x * c + l.z * s, l.y, -l.x * s + l.z * c) * talla;
	NORMAL = normalize(vec3(l.x * c * 0.6, 1.0, -l.x * s * 0.6));
	if (dos_colores && INSTANCE_CUSTOM.w > 0.5) {
		COLOR.rgb = COLOR.bgr;
	}
}

void fragment() {
	// Casi siempre se ven desde abajo: a contraluz perderían el color
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * 0.22 * dia;
	ROUGHNESS = 0.9;
}
