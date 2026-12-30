shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
// Scie di stelle che escono dal centro e passano attorno alla nave.
uniform float corsa = 0.0;
uniform float scia = 1.2;
varying float luce;
void vertex() {
	float z = -138.0 + mod(VERTEX.z + corsa * 1.6, 140.0) - UV.x * scia;
	VERTEX.z = z;
	luce = smoothstep(-138.0, -95.0, z) * (1.0 - UV.x * 0.9);
}
void fragment() {
	vec3 crema = vec3(1.0, 0.953, 0.863);
	ALBEDO = OUTPUT_IS_SRGB ? crema : pow(crema, vec3(2.2));
	ALPHA = luce;
}
