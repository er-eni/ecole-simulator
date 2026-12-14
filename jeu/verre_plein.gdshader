shader_type spatial;
// Vitre posée sur un mur plein (maisons vues de dehors, rez-de-chaussée des écoles voisines) : on croit voir une
// pièce derrière. Chaque pixel prolonge le regard jusqu'aux murs, au sol ou au plafond d'une pièce imaginaire, qui
// bouge donc avec le point de vue ; le reflet du ciel est posé par-dessus. La nuit, certaines pièces sont allumées.
render_mode unshaded, cull_back, shadows_disabled;

uniform vec3 ciel_haut : source_color = vec3(0.35, 0.5, 0.8);
uniform vec3 horizon : source_color = vec3(0.95, 0.75, 0.6);
uniform float clarte = 1.0;
// Largeur, hauteur et profondeur d'une pièce imaginaire (mètres).
uniform vec3 piece = vec3(3.4, 3.0, 3.0);

varying vec3 pos_monde;
varying vec3 normale_monde;

void vertex() {
	pos_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale_monde = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float hasard(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 vue = normalize(pos_monde - CAMERA_POSITION_WORLD);
	vec3 n = normalize(normale_monde);
	vec3 long_du_mur = abs(n.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
	// Repère de la pièce : x le long du mur, y vertical, z vers le fond.
	vec3 d = vec3(dot(vue, long_du_mur), vue.y, max(-dot(vue, n), 0.02));
	d.x = abs(d.x) < 0.001 ? 0.001 : d.x;
	d.y = abs(d.y) < 0.001 ? 0.001 : d.y;
	vec2 sur_mur = vec2(dot(pos_monde, long_du_mur), pos_monde.y);
	vec2 case_piece = floor(sur_mur / piece.xy);
	vec2 o = sur_mur - case_piece * piece.xy;
	float tx = ((d.x > 0.0 ? piece.x : 0.0) - o.x) / d.x;
	float ty = ((d.y > 0.0 ? piece.y : 0.0) - o.y) / d.y;
	float tz = piece.z / d.z;
	float t = min(min(tx, ty), tz);
	vec3 p = vec3(o, 0.0) + d * t;
	float h = hasard(case_piece);
	vec3 couleur;
	if (t == tz) {
		// Mur du fond, avec un meuble bas et un tableau.
		couleur = mix(vec3(0.62, 0.5, 0.38), vec3(0.42, 0.48, 0.55), step(0.5, h));
		vec2 q = p.xy / piece.xy;
		float x_meuble = 0.15 + 0.4 * h;
		if (q.x > x_meuble && q.x < x_meuble + 0.32 && q.y < 0.32) {
			couleur = vec3(0.22, 0.13, 0.08);
		}
		if (abs(q.x - 0.72 + 0.4 * h) < 0.09 && abs(q.y - 0.62) < 0.1) {
			couleur = vec3(0.75, 0.6, 0.3);
		}
	} else if (t == ty) {
		if (d.y < 0.0) {
			couleur = vec3(0.3, 0.19, 0.1) * (0.85 + 0.15 * step(0.5, fract(p.x * 1.6)));
		} else {
			float lampe = smoothstep(0.5, 0.15, length(vec2(p.x - piece.x * 0.5, p.z - piece.z * 0.5)));
			couleur = mix(vec3(0.7, 0.68, 0.64), vec3(1.0, 0.95, 0.8), lampe);
		}
	} else {
		couleur = vec3(0.45, 0.36, 0.28);
	}
	// Plus sombre dans les coins du fond ; de jour l'intérieur paraît sombre, de nuit il est allumé ou éteint.
	couleur *= 1.0 - 0.3 * clamp(p.z / piece.z, 0.0, 1.0);
	float allume = step(0.35, hasard(case_piece + 7.0));
	float lumiere = mix(mix(0.12, 1.15, allume), 0.6, clarte);
	couleur *= lumiere;
	float rasant = pow(1.0 - min(abs(dot(vue, n)), 1.0), 3.0);
	vec3 r = reflect(vue, n);
	vec3 reflet = mix(horizon, ciel_haut, clamp(r.y * 1.8, 0.0, 1.0));
	reflet = mix(reflet, horizon * 0.35, clamp(-r.y * 4.0, 0.0, 1.0));
	float u = (pos_monde.x + pos_monde.z) * 0.6 + pos_monde.y * 0.9 + (r.x + r.z) * 2.5;
	float bande = smoothstep(0.93, 1.0, sin(u * 2.0)) * 0.8 + smoothstep(0.985, 1.0, sin(u * 4.3 + 1.7)) * 0.6;
	couleur = mix(couleur, reflet, clamp(0.16 + rasant * 0.8, 0.0, 0.85));
	ALBEDO = mix(couleur, vec3(0.3 + 0.7 * clarte), min(bande, 1.0) * (0.08 + 0.2 * clarte));
}
