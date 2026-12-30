shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Pianeta: superficie 2:1, lato in ombra, bordo d'aria. `dissolvi` lo cancella a chiazze.
#include "res://shader/comune.gdshaderinc"
uniform sampler2D superficie : repeat_enable, filter_linear_mipmap;
uniform vec3 aria = vec3(0.6, 0.8, 0.9);
uniform vec3 ombra = vec3(0.13, 0.11, 0.2);
uniform vec3 verso_luce = vec3(-0.62, 0.5, 0.6);
uniform float dissolvi = 0.0;
varying vec3 n;
varying float lontano;
void vertex() {
	n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	lontano = smoothstep(-90.0, -190.0, (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).z);
}
void fragment() {
	vec3 t = texture(superficie, UV).rgb;
	if (dissolvi > 0.0 && dot(t, vec3(0.34)) * 0.55 + texture(superficie, UV * vec2(3.0, 3.0)).g * 0.45 < dissolvi) { discard; }
	float g = smoothstep(-0.25, 0.6, dot(normalize(n), normalize(verso_luce)));
	vec3 c = t * mix(ombra, vec3(1.0), g);
	float b = 1.0 - max(dot(normalize(NORMAL), VIEW), 0.0);
	c += aria * b * b * b * (0.15 + g * 0.75);
	c = mix(c, foschia, lontano * 0.55);
	ALBEDO = schermo(spegni(c), OUTPUT_IS_SRGB);
}
