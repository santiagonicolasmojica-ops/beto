shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
// Anelli di un pianeta, disegnati su un quadrato.
#include "res://shader/comune.gdshaderinc"
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
uniform vec3 tinta = vec3(0.95, 0.83, 0.64);
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float f = texture(rumore, vec2(r * 1.3, 0.37)).r;
	ALBEDO = schermo(spegni(tinta * (0.55 + f * 0.6)), OUTPUT_IS_SRGB);
	ALPHA = smoothstep(0.58, 0.61, r) * (1.0 - smoothstep(0.96, 1.0, r)) * (0.25 + 0.75 * smoothstep(0.3, 0.6, f)) * (1.0 - 0.85 * smoothstep(0.025, 0.01, abs(r - 0.82)));
}
