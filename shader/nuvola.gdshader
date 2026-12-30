shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
// Nuvola o velo: il PNG da' forma (alfa) e luce (grigio), i colori vengono dalla tappa.
#include "res://shader/comune.gdshaderinc"
uniform sampler2D immagine : repeat_disable, filter_linear_mipmap;
uniform vec3 luce = vec3(1.0);
uniform vec3 ombra = vec3(0.3);
uniform float forza = 1.0;
varying float vista;
varying float lontana;
void vertex() {
	float z = (MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
	vista = smoothstep(-185.0, -130.0, z) * (1.0 - smoothstep(-16.0, -4.0, z));
	lontana = smoothstep(-50.0, -170.0, z);
}
void fragment() {
	vec4 t = texture(immagine, UV);
	vec3 c = mix(ombra, luce, t.r);
	c = mix(c, foschia, lontana * 0.65) + luce * lampo * 0.45 * t.r;
	ALBEDO = schermo(spegni(c), OUTPUT_IS_SRGB);
	ALPHA = t.a * forza * vista;
}
