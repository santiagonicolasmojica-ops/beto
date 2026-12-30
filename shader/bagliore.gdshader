shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
// Alone rotondo (coda = 0) oppure coda di cometa (coda = 1).
#include "res://shader/comune.gdshaderinc"
uniform vec3 tinta = vec3(1.0, 0.9, 0.7);
uniform float forza = 0.6;
uniform float nucleo = 0.0;   // raggio gia' coperto dal pianeta, 0..1
uniform float coda = 0.0;
varying float vista;
void vertex() {
	float z = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).z;
	vista = smoothstep(-195.0, -150.0, z) * (1.0 - smoothstep(-14.0, -4.0, z));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = clamp(1.0 - (length(p) - nucleo) / (1.0 - nucleo), 0.0, 1.0);
	a *= a * a;
	if (coda > 0.5) {
		float l = UV.x;
		float larga = 0.06 + l * 0.75;
		a = exp(-p.y * p.y / (larga * larga) * 4.0) * pow(1.0 - l, 1.6) * smoothstep(0.0, 0.02, l) * smoothstep(1.0, 0.8, abs(p.y));
	}
	ALBEDO = schermo(spegni(tinta), OUTPUT_IS_SRGB);
	ALPHA = a * forza * vista;
}
