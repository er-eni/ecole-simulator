// Contour lumineux pulsé des objets interactifs (appliqué en material_overlay).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 couleur : source_color = vec4(1.0, 0.75, 0.2, 1.0);
uniform float intensite = 0.6;
uniform float vitesse = 6.0;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float pulsation = 0.65 + 0.35 * sin(TIME * vitesse);
	ALBEDO = couleur.rgb * (fresnel * 1.2 + 0.32) * intensite * pulsation;
}
