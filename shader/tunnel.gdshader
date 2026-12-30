shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Il tubo: un disegno per ogni fase. Il cambio arriva dal centro verso il giocatore.
uniform float fase_prima = 0.0;
uniform float fase = 0.0;
uniform float cambio = 1.0;   // 0 = appena iniziato, 1 = finito
uniform float corsa = 0.0;    // quanto e' scorso il tubo
uniform float tempo = 0.0;
uniform float battito = 0.0;
uniform float colore = 1.0;   // scende quando il segnale si spegne
varying vec3 q;

vec3 rgb(float r, float g, float b) { return vec3(r, g, b) / 255.0; }
float caso(float n) { return fract(sin(n * 127.1 + 3.7) * 43758.5); }
float finestre(float a, float z, float n) {
	vec2 c = vec2(a * n, z * 0.5);
	vec2 f = fract(c);
	float accesa = step(0.55, caso(floor(c.x) * 7.0 + mod(floor(c.y), 97.0) * 13.0));
	return accesa * step(0.25, f.x) * step(f.x, 0.75) * step(0.2, f.y) * step(f.y, 0.8);
}
vec3 disegno(float s, float a, float z, float d) {
	if (s < 0.5 || s > 4.5) { // Tetti e Miraggio: palazzi con finestre accese
		bool tetti = s < 0.5;
		float k = floor(d * 6.0 + 0.35 * sin(a * 18.85));
		vec3 c = tetti ? mix(rgb(58.0, 52.0, 84.0), rgb(214.0, 142.0, 122.0), clamp(k / 4.0, 0.0, 1.0))
			: mix(rgb(150.0, 128.0, 146.0), rgb(186.0, 158.0, 160.0), step(0.5, fract(a * 12.0 + tempo * 0.02)));
		float m = tetti ? 0.0 : 1.0;
		float i = floor(a * 20.0);
		float y = fract(z / 46.0 + caso(i + m * 31.0));
		if (y < 0.3 + 0.35 * caso(i * 3.0 + m)) {
			vec3 g = tetti ? rgb(38.0, 34.0, 58.0) : rgb(92.0, 78.0, 104.0);
			if (caso(i * 9.0) > 0.5) { g *= 0.85; }
			c = mix(g, rgb(255.0, 217.0, 143.0), finestre(a, z, 60.0));
		}
		return c;
	}
	if (s < 1.5) { // Orbita: spazio aperto con linee sottili
		float k = step(0.0, sin(a * 12.57 + z * 0.03 + sin(z * 0.02) * 2.0));
		vec3 c = mix(rgb(13.0, 58.0, 69.0), rgb(9.0, 46.0, 56.0), k);
		float l = smoothstep(0.94, 0.97, fract(z * 0.05)) + smoothstep(0.985, 0.99, fract(a * 12.0));
		return mix(c, rgb(40.0, 104.0, 112.0), clamp(l, 0.0, 1.0) * 0.7);
	}
	if (s < 2.5) { // Strappo: strisce a spirale
		float f = fract(a * 6.0 + z * 0.022);
		vec3 c = mix(rgb(88.0, 26.0, 52.0), rgb(118.0, 40.0, 64.0), step(0.5, f));
		if (f > 0.82 && fract(z * 0.04) < 0.5 + 0.2 * battito) { c = rgb(196.0, 140.0, 78.0); }
		return c;
	}
	if (s < 3.5) { // Deriva: fiori psichedelici che si aprono
		float k = mod(floor(z * 0.075 + 0.55 * sin(a * 50.27 + tempo * 0.4) + 0.3 * sin(a * 18.85 - tempo * 0.6)), 5.0);
		if (k < 1.0) { return rgb(206.0, 168.0, 104.0); }
		if (k < 2.0) { return rgb(164.0, 84.0, 112.0); }
		if (k < 3.0) { return rgb(62.0, 122.0, 126.0); }
		if (k < 4.0) { return rgb(196.0, 122.0, 92.0); }
		return rgb(38.0, 66.0, 92.0);
	}
	// Lontananza: pioggia e finestre sospese
	float k = floor(d * 5.0 + 0.3 * sin(a * 12.57 + tempo * 0.2));
	vec3 c = mix(rgb(30.0, 54.0, 74.0), rgb(52.0, 88.0, 108.0), clamp(k / 4.0, 0.0, 1.0));
	float colonna = floor(a * 220.0);
	float goccia = step(0.96, caso(colonna)) * step(fract(z * 0.03 + caso(colonna + 5.0)), 0.25);
	c = mix(c, rgb(159.0, 188.0, 196.0), goccia * 0.8);
	float i = floor(a * 14.0);
	float y = fract(z / 34.0 + caso(i));
	if (y < 0.18 && caso(i * 5.0) > 0.4) { c = mix(c, rgb(233.0, 197.0, 126.0), finestre(a, z * 0.5, 42.0)); }
	return c;
}
vec3 lontano(float s) {
	if (s < 0.5) { return rgb(232.0, 170.0, 140.0); }
	if (s < 1.5) { return rgb(24.0, 82.0, 94.0); }
	if (s < 2.5) { return rgb(190.0, 112.0, 84.0); }
	if (s < 3.5) { return rgb(206.0, 168.0, 104.0); }
	if (s < 4.5) { return rgb(98.0, 126.0, 142.0); }
	return rgb(226.0, 204.0, 188.0);
}
void vertex() { q = VERTEX; }
void fragment() {
	float a = atan(q.x, -q.y) / TAU + 0.5;
	float d = clamp(-q.z / 140.0, 0.0, 1.0);
	float soglia = 1.0 - cambio * 1.1;
	float s = d > soglia ? fase : fase_prima;
	vec3 c = mix(disegno(s, a, q.z - corsa, d), lontano(s), smoothstep(0.45, 0.95, d));
	if (cambio < 1.0 && abs(d - soglia) < 0.012) { c = vec3(1.0, 0.953, 0.863); }
	float grigio = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(grigio * vec3(0.72, 0.78, 0.88), c, colore);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
