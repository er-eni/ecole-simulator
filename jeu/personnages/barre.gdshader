shader_type spatial;
// Barre de progression toujours face à la caméra (XP des élèves).
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled;

instance uniform float progression : hint_range(0.0, 1.0) = 0.0;
uniform vec4 couleur_fond : source_color = vec4(0.1, 0.12, 0.2, 0.85);
uniform vec4 couleur_debut : source_color = vec4(0.37, 0.66, 1.0, 1.0);
uniform vec4 couleur_fin : source_color = vec4(1.0, 0.71, 0.15, 1.0);

void vertex() {
	// Billboard qui conserve l'échelle du nœud.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
		INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
		MODEL_MATRIX[3]);
}

void fragment() {
	vec2 uv = UV;
	float bord = 0.12;
	bool cadre = uv.y < bord || uv.y > 1.0 - bord || uv.x < bord * 0.08 || uv.x > 1.0 - bord * 0.08;
	vec4 c = couleur_fond;
	if (!cadre && uv.x < progression) {
		c = mix(couleur_debut, couleur_fin, progression);
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
