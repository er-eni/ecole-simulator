class_name DecorAmeliorations
extends RefCounted
## Décor ajouté en cours de partie à l'école de Nantes : équipements de confort achetés et
## manifestation des profs. Uniquement du visuel : les règles sont dans ModeleEcole.

const ROUGE_PANCARTE := Color(0.83, 0.05, 0.08)
const JAUNE_PANCARTE := Color(1.0, 0.84, 0.05)
const JAUNE_GILET := Color(0.86, 0.98, 0.1)
const GRIS_REFLECHISSANT := Color(0.8, 0.82, 0.86)

## Devant l'entrée (de part et d'autre de la porte, visibles depuis le hall).
const PLACES_MANIF: Array[Vector3] = [
	Vector3(-1.7, 0, 9.7), Vector3(1.7, 0, 9.8), Vector3(-3.2, 0, 10.4), Vector3(-0.6, 0, 11.2),
	Vector3(-4.8, 0, 9.8), Vector3(1.1, 0, 12.0), Vector3(-2.4, 0, 11.8), Vector3(-5.6, 0, 11.4),
]


## Construit l'équipement de confort demandé et renvoie son nœud racine.
static func confort(parent: Node3D, id: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Confort_" + id
	parent.add_child(n)
	match id:
		"plantes":
			for p: Vector3 in [Vector3(-3.5, 0, 7.4), Vector3(3.5, 0, 7.4), Vector3(-0.6, 0, -9.4),
					Vector3(0.6, 0, -9.4), Vector3(-6.0, 0, -2.65), Vector3(6.0, 0, -2.65)]:
				Modeles.meuble(n, "pottedPlant", p, 0.0, 2.4)
		"fontaine":
			var p := Vector3(1.2, 0, -2.6)
			Construction.boite(n, Vector3(0.42, 1.0, 0.4), p + Vector3(0, 0.5, 0), Color(0.93, 0.94, 0.96))
			Construction.cylindre(n, 0.18, 0.45, p + Vector3(0, 1.23, 0), Color(0.35, 0.7, 1.0))
			Construction.boite(n, Vector3(0.1, 0.05, 0.06), p + Vector3(-0.08, 0.82, -0.22), Palette.ELEVE)
			Construction.boite(n, Vector3(0.1, 0.05, 0.06), p + Vector3(0.08, 0.82, -0.22), Palette.DANGER)
			Construction.collision_boite(n, Vector3(0.42, 1.4, 0.4), p + Vector3(0, 0.7, 0))
		"chauffage":
			# Radiateurs sous les fenêtres du mur nord des deux salles
			var xs: Array[float] = []
			for centre in PlanNantes.CENTRES_SALLES_X:
				xs.append_array([centre - 4.0, centre + 4.0])
			for x in xs:
				var z := PlanNantes.Z_MIN + PlanNantes.EPAISSEUR * 0.5 + 0.08
				for i in 8:
					Construction.boite(n, Vector3(0.11, 0.58, 0.1), Vector3(x - 0.49 + i * 0.14, 0.45, z), Color(0.97, 0.97, 0.95))
				Construction.boite(n, Vector3(1.16, 0.05, 0.12), Vector3(x, 0.76, z), Color(0.97, 0.55, 0.2), 0.8)
		"canapes":
			Modeles.meuble(n, "loungeSofa", Vector3(5.75, 0, 3.8), 90.0)
			Modeles.meuble(n, "rugRounded", Vector3(7.2, 0.03, 3.8), 90.0)
			Modeles.meuble(n, "tableCoffee", Vector3(7.1, 0.04, 3.8), 90.0)
			Construction.collision_boite(n, Vector3(1.0, 0.8, 2.2), Vector3(5.75, 0.4, 3.8))
		"clim":
			var z_nord := PlanNantes.Z_MIN + PlanNantes.EPAISSEUR * 0.5 + 0.13
			for centre in PlanNantes.CENTRES_SALLES_X:
				_climatiseur(n, Vector3(centre - 2.8, 2.82, z_nord), 0.0)
				_climatiseur(n, Vector3(centre + 2.8, 2.82, z_nord), 0.0)
			_climatiseur(n, Vector3(-4.75, 2.7, 4.0), 90.0)
	return n


static func _climatiseur(parent: Node3D, position: Vector3, rotation_y: float) -> void:
	var c := Node3D.new()
	c.position = position
	c.rotation_degrees.y = rotation_y
	parent.add_child(c)
	Construction.boite(c, Vector3(1.2, 0.34, 0.26), Vector3.ZERO, Color(0.95, 0.96, 0.98))
	Construction.boite(c, Vector3(1.05, 0.05, 0.02), Vector3(0, -0.1, 0.135), Palette.METAL)
	Construction.boite(c, Vector3(0.08, 0.04, 0.02), Vector3(0.45, 0.07, 0.135), Palette.ACCENT_2, 2.0)


## Manifestation devant l'école : gilets jaunes et pancartes CGT rouges et jaunes.
static func manifestation(parent: Node3D) -> Node3D:
	var m := Node3D.new()
	m.name = "Manifestation"
	parent.add_child(m)
	for i in mini(Equilibrage.MANIFESTANTS_NB, PLACES_MANIF.size()):
		var p := Personnage.creer(m, PLACES_MANIF[i])
		p.rotation.y = PI + randf_range(-0.25, 0.25)   # face à l'école
		p.animation_repos = "emote-yes" if i % 3 == 0 else "idle"
		_gilet(p)
		if i == 0:
			_pancarte(p, Textes.t("manif.slogan_cafe"), ROUGE_PANCARTE, JAUNE_PANCARTE, Vector2(1.6, 0.7), 52)
		else:
			var rouge := i % 2 == 0
			_pancarte(p, Textes.t("manif.sigle"), ROUGE_PANCARTE if rouge else JAUNE_PANCARTE,
				JAUNE_PANCARTE if rouge else ROUGE_PANCARTE, Vector2(0.85, 0.55), 80)
	return m


## Manifestation des étudiants (satisfaction au plus bas), de l'autre côté de l'entrée.
static func manifestation_etudiants(parent: Node3D) -> Node3D:
	var m := Node3D.new()
	m.name = "ManifestationEtudiants"
	parent.add_child(m)
	var slogans := [Textes.t("manif.etudiants_1"), Textes.t("manif.etudiants_2"), Textes.t("manif.etudiants_3")]
	for i in mini(Equilibrage.MANIFESTANTS_NB, PLACES_MANIF.size()):
		var place := PLACES_MANIF[i]
		var p := Personnage.creer(m, Vector3(absf(place.x) + 1.2, 0, place.z))
		p.rotation.y = PI + randf_range(-0.25, 0.25)
		p.animation_repos = "emote-no" if i % 2 == 0 else "idle"
		_pancarte(p, slogans[i % slogans.size()], Color.WHITE, ROUGE_PANCARTE if i % 2 == 0 else Palette.FOND_SOMBRE,
			Vector2(1.15, 0.6), 44)
	return m


static func _gilet(p: Personnage) -> void:
	Construction.boite(p, Vector3(0.56, 0.4, 0.42), Vector3(0, 0.54, 0), JAUNE_GILET)
	Construction.boite(p, Vector3(0.58, 0.05, 0.44), Vector3(0, 0.46, 0), GRIS_REFLECHISSANT, 0.6)
	Construction.boite(p, Vector3(0.58, 0.05, 0.44), Vector3(0, 0.56, 0), GRIS_REFLECHISSANT, 0.6)


static func _pancarte(p: Personnage, texte: String, fond: Color, encre: Color, taille: Vector2, police: int) -> void:
	var support := Node3D.new()
	support.position = Vector3(0.42, 0.0, 0.16)
	p.add_child(support)
	Construction.cylindre(support, 0.025, 1.5, Vector3(0, 1.25, 0), Palette.BOIS)
	var haut := 2.0 + taille.y * 0.5
	Construction.boite(support, Vector3(taille.x, taille.y, 0.04), Vector3(0, haut, 0), fond)
	for face: float in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = texte
		l.font = StyleJeu.police_noire
		l.font_size = police
		l.outline_size = 0
		l.modulate = encre
		l.pixel_size = 0.0042
		l.double_sided = false
		l.position = Vector3(0, haut, 0.025 * face)
		l.rotation.y = 0.0 if face > 0.0 else PI
		support.add_child(l)
	# La pancarte s'agite
	var tw := support.create_tween().set_loops()
	var amplitude := randf_range(0.07, 0.13)
	var duree := randf_range(0.28, 0.45)
	tw.tween_property(support, "rotation:z", amplitude, duree).set_trans(Tween.TRANS_SINE)
	tw.tween_property(support, "rotation:z", -amplitude, duree).set_trans(Tween.TRANS_SINE)
