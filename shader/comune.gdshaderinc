// Parti comuni agli elementi del cielo.
global uniform float colore;   // scende quando il segnale si spegne: tutto ingrigisce
global uniform float lampo;    // bagliore dei temporali, 0..1
global uniform vec3 foschia;   // colore in cui si perdono le cose lontane

vec3 spegni(vec3 c) {
	float grigio = dot(c, vec3(0.3, 0.59, 0.11));
	return mix(grigio * vec3(0.72, 0.78, 0.88), c, colore);
}
vec3 schermo(vec3 c, bool srgb) { return srgb ? c : pow(max(c, vec3(0.0)), vec3(2.2)); }
