shader_type spatial;
// Verre transparent : une légère teinte, le reflet du ciel (plus fort en vue rasante) et deux bandes de lumière qui
// glissent sur la vitre quand on se déplace. Sans éclairage ni ombre : même rendu sur le web. Voir Construction.vitre.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 teinte : source_color = vec3(0.6, 0.82, 0.9);
uniform vec3 ciel_haut : source_color = vec3(0.35, 0.5, 0.8);
uniform vec3 horizon : source_color = vec3(0.95, 0.75, 0.6);
// 1 en plein jour, 0 la nuit (réglée par CycleJour).
uniform float clarte = 1.0;
uniform float opacite = 0.1;

varying vec3 pos_monde;
varying vec3 normale_monde;

void vertex() {
	pos_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale_monde = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 vue = normalize(pos_monde - CAMERA_POSITION_WORLD);
	vec3 n = normalize(normale_monde);
	float rasant = pow(1.0 - min(abs(dot(vue, n)), 1.0), 3.0);
	vec3 r = reflect(vue, n);
	vec3 reflet = mix(horizon, ciel_haut, clamp(r.y * 1.8, 0.0, 1.0));
	reflet = mix(reflet, horizon * 0.35, clamp(-r.y * 4.0, 0.0, 1.0));
	// Bandes diagonales : fixées dans le monde mais décalées par la direction réfléchie.
	float u = (pos_monde.x + pos_monde.z) * 0.6 + pos_monde.y * 0.9 + (r.x + r.z) * 2.5;
	float bande = smoothstep(0.93, 1.0, sin(u * 2.0)) * 0.8 + smoothstep(0.985, 1.0, sin(u * 4.3 + 1.7)) * 0.6;
	bande *= 0.25 + 0.75 * clarte;
	vec3 base = mix(teinte * (0.2 + 0.8 * clarte), reflet, clamp(rasant * 1.5 + 0.3, 0.0, 1.0));
	ALBEDO = mix(base, vec3(0.3 + 0.7 * clarte), min(bande, 1.0));
	ALPHA = clamp(opacite + rasant * 0.6 + bande * 0.2, 0.0, 0.8);
}
