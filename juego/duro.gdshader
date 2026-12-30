shader_type spatial;
// Metal, polímero, correas y goma. Con `pintado` = 0 el color ya viene en los vértices; si no, manda el tono y los vértices traen sombra y filo.
uniform float pintado = 0.0;
uniform vec3 tono : source_color = vec3(0.2);
uniform vec3 tono_b : source_color = vec3(0.2);
uniform vec3 tono_c : source_color = vec3(0.2);
uniform sampler2D manchas : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform float camuflado = 0.0;
uniform float escala = 4.0;
uniform float aspereza = 0.62;
uniform float metal = 0.0;
uniform float aclara = 0.0;
uniform float correas = 0.0;    // el nylon negro del equipo, desteñido por el polvo
varying vec3 suyo;

void vertex() {
	suyo = VERTEX;
}

void fragment() {
	vec4 fina = texture(manchas, UV * 9.0);
	if (pintado > 0.5) {
		vec4 m = texture(manchas, UV * escala);
		vec3 c = mix(tono, mix(mix(tono, tono_b, m.r), tono_c, m.g), camuflado);
		c *= 0.93 + 0.10 * fina.r;
		float filo = smoothstep(0.60, 0.92, COLOR.g);
		c = mix(c, c * 1.6 + 0.035, filo * 0.55);
		ALBEDO = c * mix(0.30, 1.0, COLOR.r);
		AO = mix(0.4, 1.0, COLOR.r);
		ROUGHNESS = clamp(aspereza + 0.10 * fina.g - 0.12 * filo, 0.15, 1.0);
		METALLIC = metal;
		SPECULAR = 0.42;
	} else {
		vec3 c = COLOR.rgb;
		float nylon = correas * (1.0 - smoothstep(0.10, 0.24, dot(c, vec3(0.333)))) * (1.0 - smoothstep(0.30, 0.55, COLOR.a));
		c = mix(c, vec3(0.255, 0.230, 0.170) * (0.62 + 2.6 * dot(c, vec3(0.333))), nylon * 0.85);
		ALBEDO = c * (0.90 + 0.14 * fina.r) + aclara;
		ROUGHNESS = clamp(1.0 - COLOR.a + 0.06 * fina.g, 0.15, 1.0);
		SPECULAR = 0.10 + 0.55 * COLOR.a;
	}
	AO_LIGHT_AFFECT = 0.3;
}
