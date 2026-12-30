shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, shadows_disabled, depth_draw_never;
// Costellazione: si disegna una linea alla volta. UV2.x = quando compare, UV2.y = 1 stella, 0 linea.
uniform float svelato = 1.0;
uniform float alfa = 1.0;
uniform float tempo = 0.0;
varying vec2 dati;
void vertex() { dati = UV2; }
void fragment() {
	float a;
	if (dati.y > 0.5) {
		vec2 p = UV * 2.0 - 1.0;
		float d = length(p);
		float nata = smoothstep(dati.x, dati.x + 0.05, svelato);
		float raggi = max(0.0, 1.0 - abs(p.x) * 14.0) + max(0.0, 1.0 - abs(p.y) * 14.0);
		a = smoothstep(0.24, 0.14, d) + 0.5 * pow(max(0.0, 1.0 - d), 3.0) + raggi * max(0.0, 1.0 - d) * 0.5;
		a *= nata * (0.85 + 0.15 * sin(tempo * 2.0 + dati.x * 50.0)) * (1.0 + 1.5 * nata * (1.0 - smoothstep(dati.x + 0.05, dati.x + 0.25, svelato)));
	} else {
		a = step(dati.x, svelato) * 0.5 * smoothstep(0.0, 0.35, 0.5 - abs(UV.y - 0.5));
	}
	vec3 c = mix(vec3(0.62, 0.82, 0.86), vec3(1.0, 0.953, 0.863), dati.y);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = clamp(a, 0.0, 1.0) * alfa;
}
