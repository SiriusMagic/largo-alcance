// Cielo cubierto: dos capas de nubes de ruido que se mueven despacio.
shader_type sky;

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 claro : source_color = vec3(0.70, 0.73, 0.75);
uniform vec3 oscuro : source_color = vec3(0.30, 0.34, 0.38);
uniform vec3 horizonte : source_color = vec3(0.66, 0.69, 0.70);

void sky() {
	vec3 d = EYEDIR;
	float alto = max(d.y, 0.0);
	vec2 p = d.xz / (alto + 0.16);
	float a = texture(ruido, p * 0.075 + vec2(TIME * 0.0011, TIME * 0.0005)).r;
	float b = texture(ruido, p * 0.21 + vec2(a * 0.12 - TIME * 0.0016, 0.3)).r;
	float c = texture(ruido, p * 0.62 + vec2(b * 0.05)).r;
	float nube = smoothstep(0.28, 0.74, a * 0.60 + b * 0.30 + c * 0.10);
	vec3 color = mix(claro, oscuro, nube);
	// Borde claro donde la nube se abre
	color += vec3(0.05) * smoothstep(0.45, 0.30, nube);
	COLOR = mix(horizonte, color, smoothstep(0.015, 0.30, alto));
}
