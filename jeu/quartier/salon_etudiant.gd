class_name SalonEtudiant
extends RefCounted
## Le salon étudiant : un grand hangar avec des stands (un par école voisine). Au stand de notre école, maintenir [E]
## pour payer l'emplacement : les arrivées d'étudiants sont multipliées un moment (EvenementsEcole.acheter_stand).
## Présent en ligne seulement (au nord-ouest du carrefour, derrière les commerces).

const LARGEUR := 32.0
const PROFONDEUR := 22.0
const HAUTEUR := 8.0
const ACIER := Color(0.62, 0.66, 0.72)
const FOND := Color(0.82, 0.8, 0.76)


static func construire(q: Quartier, pos: Vector3, lacet: float) -> void:
	var b := q._poser_lieu("salon_etudiant", pos, lacet)
	# Dalle, fond et côtés ; la façade (côté route, z = -2) a une large porte au milieu.
	Construction.boite(b, Vector3(LARGEUR, 0.06, PROFONDEUR), Vector3(0, 0.03, PROFONDEUR * 0.5 - 2.0), Color(0.72, 0.72, 0.74))
	Construction.boite_solide(b, Vector3(LARGEUR, HAUTEUR, 0.3), Vector3(0, HAUTEUR * 0.5, PROFONDEUR - 2.0), ACIER)
	for x: float in [-LARGEUR * 0.5, LARGEUR * 0.5]:
		Construction.boite_solide(b, Vector3(0.3, HAUTEUR, PROFONDEUR), Vector3(x, HAUTEUR * 0.5, PROFONDEUR * 0.5 - 2.0), ACIER)
	for x: float in [-10.5, 10.5]:
		Construction.boite_solide(b, Vector3(11.0, HAUTEUR, 0.3), Vector3(x, HAUTEUR * 0.5, -2.0), ACIER)
	Construction.boite(b, Vector3(10.0, 2.0, 0.3), Vector3(0, HAUTEUR - 1.0, -2.0), ACIER)
	# Toit en deux pentes
	for cote: float in [-1.0, 1.0]:
		var pente := Construction.boite(b, Vector3(LARGEUR * 0.55, 0.3, PROFONDEUR + 1.0), Vector3(cote * LARGEUR * 0.24, HAUTEUR + 1.2, PROFONDEUR * 0.5 - 2.0), FOND)
		pente.rotation.z = -cote * deg_to_rad(12.0)
	q.texte_3d(b, Textes.t("salon_etudiant.enseigne"), Vector3(0, HAUTEUR - 1.0, -2.2), 180, Color(1.0, 0.85, 0.35), PI)
	# Éclairage intérieur doux
	for x: float in [-9.0, 0.0, 9.0]:
		for z: float in [3.0, 12.0]:
			var lampe := OmniLight3D.new()
			lampe.position = Vector3(x, HAUTEUR - 1.5, z)
			lampe.omni_range = 13.0
			lampe.light_energy = 0.8 * Ambiance.facteur_rendu()
			lampe.light_color = Ambiance.LAMPE
			b.add_child(lampe)
	# Stands : trois rangées de trois, celui du milieu du fond est le nôtre.
	var villes := DonneesEcoles.ORDRE
	var i := 0
	for rang in 3:
		for col in 3:
			var x := -9.0 + col * 9.0
			var z := 4.5 + rang * 6.0
			var notre := rang == 1 and col == 1
			if notre:
				_stand_joueur(q, b, Vector3(x, 0, z))
			else:
				var ville: String = villes[i % villes.size()]
				i += 1
				_stand(q, b, Vector3(x, 0, z), str(DonneesEcoles.ECOLES[ville]["nom"]), DonneesEcoles.couleur(ville, "enseigne"))


static func _stand(q: Quartier, b: Node3D, p: Vector3, nom: String, couleur: Color) -> void:
	Construction.boite_solide(b, Vector3(4.0, 1.0, 1.2), p + Vector3(0, 0.5, 0), Palette.BOIS)
	Construction.boite(b, Vector3(4.2, 0.06, 1.4), p + Vector3(0, 1.03, 0), couleur)
	Construction.boite(b, Vector3(4.0, 1.6, 0.08), p + Vector3(0, 2.0, 0.7), couleur)
	Construction.boite(b, Vector3(0.1, 2.8, 0.1), p + Vector3(-2.0, 1.4, 0.7), ACIER)
	Construction.boite(b, Vector3(0.1, 2.8, 0.1), p + Vector3(2.0, 1.4, 0.7), ACIER)
	q.texte_3d(b, nom, p + Vector3(0, 2.0, 0.62), 60, Color.WHITE, PI)
	var hote := Personnage.creer(b, p + Vector3(0.0, 0, 1.2))
	hote.rotation.y = PI
	hote.position.z = p.z + 1.2


static func _stand_joueur(q: Quartier, b: Node3D, p: Vector3) -> void:
	_stand(q, b, p, Textes.t("salon_etudiant.notre_stand"), Palette.ACCENT)
	Construction.boite(b, Vector3(4.6, 0.12, 2.2), p + Vector3(0, 0.06, 0.2), Palette.ACCENT.darkened(0.3))
	var etiquette := q.texte_3d(b, Textes.t("salon_etudiant.prix", {"prix": "?"}), p + Vector3(0, 3.1, 0), 40, Palette.ACCENT, PI)
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var zone := Construction.zone_interaction(b, Vector3(4.2, 1.8, 1.6), p + Vector3(0, 0.9, -0.2),
		Textes.t("salon_etudiant.action"), 1.5, null)
	zone.verificateur = func() -> String:
		var ev := EtatJeu.ecole().evenements
		etiquette.text = Textes.t("salon_etudiant.prix", {"prix": FormatNombres.argent(ev.prix_stand())})
		if ev.salon_actif():
			return Textes.t("salon_etudiant.actif", {"secondes": ceili(ev.salon_restant)})
		if ev.salon_recharge > 0.0:
			return Textes.t("salon_etudiant.recharge", {"secondes": ceili(ev.salon_recharge)})
		var manque := ev.prix_stand() - EtatJeu.argent
		return Textes.t("bloque.argent", {"montant": FormatNombres.argent(manque)}) if manque > 0.0 else ""
	zone.interaction_terminee.connect(func(_j: Node) -> void: EtatJeu.ecole().evenements.acheter_stand())
	q.zones["salon_etudiant"] = zone
