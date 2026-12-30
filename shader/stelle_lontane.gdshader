shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, shadows_disabled, depth_draw_never;
// Stelle ferme sul fondo, che tremolano. UV2.x = soglia di densita', UV2.y = fase del tremolio.
uniform float densita = 1.0;
uniform float tempo = 0.0;
varying float luce;
varying vec3 tinta;
void vertex() {
	luce = smoothstep(UV2.x - 0.05, UV2.x + 0.05, densita) * (0.6 + 0.4 * sin(tempo * (0.8 + UV2.y) + UV2.y * 40.0));
	tinta = mix(vec3(1.0, 0.86, 0.68), vec3(0.78, 0.9, 1.0), fract(UV2.y * 7.0));
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = OUTPUT_IS_SRGB ? tinta : pow(tinta, vec3(2.2));
	ALPHA = (smoothstep(0.45, 0.2, d) + 0.35 * max(0.0, 1.0 - d)) * luce;
}
