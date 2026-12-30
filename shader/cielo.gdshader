shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
// Fondo del cielo: sfumatura e nebulosa che si apre dal centro. Nessuna parete.
#include "res://shader/comune.gdshaderinc"
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
uniform vec3 centro = vec3(0.1);
uniform vec3 medio = vec3(0.05);
uniform vec3 bordo = vec3(0.02);
uniform vec3 nebula_a = vec3(0.3);
uniform vec3 nebula_b = vec3(0.3);
uniform float nebula = 0.5;
uniform float orizzonte = 0.0;  // 0 = luce al centro, 1 = luce in basso come al tramonto
uniform float onde = 0.0;       // quanto la nebulosa ondeggia
uniform float corsa = 0.0;
uniform float tempo = 0.0;
uniform float buio = 0.0;       // abbassa il cielo quando nasce una costellazione
varying vec2 q;

void vertex() { q = VERTEX.xy; }

void fragment() {
	vec2 p = q / 195.0;
	float r = length(p);
	vec2 w = onde * 0.07 * vec2(sin(p.y * 9.0 + tempo * 0.5), cos(p.x * 8.0 - tempo * 0.4));
	// due copie del rumore che si allargano a turno: si ha sempre l'impressione di avanzare
	float k = fract(corsa);
	vec3 n1 = texture(rumore, (p + w) * 0.62 * exp2(-k) + 0.31).rgb;
	vec3 n2 = texture(rumore, (p + w).yx * 0.62 * exp2(-fract(k + 0.5)) + 0.77).rgb;
	vec3 n = mix(n2, n1, 1.0 - abs(2.0 * k - 1.0));
	float t = mix(r * 1.15, 0.5 + p.y * 0.75, orizzonte) + (n.b - 0.5) * 0.35;
	vec3 c = mix(mix(centro, medio, smoothstep(0.0, 0.42, t)), bordo, smoothstep(0.35, 1.05, t));
	float massa = smoothstep(0.42, 0.95, n.r * 0.75 + n.g * 0.35);
	vec3 tinta = mix(nebula_a, nebula_b, smoothstep(0.3, 0.7, n.b));
	c = mix(c, tinta, massa * nebula);
	c += tinta * n.g * n.g * massa * nebula * 0.35;
	c += nebula_a * lampo * massa * 0.5;
	c *= 1.0 - buio * 0.45;
	c += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5) - 0.5) / 160.0;
	ALBEDO = schermo(spegni(c), OUTPUT_IS_SRGB);
}
