class_name ParcelleDistante
extends RefCounted
## Le décor d'une parcelle qui n'est pas la mienne : pelouse, route, façade de l'école de son propriétaire
## (taille et couleurs selon son niveau) et panneau « Parcelle de … ». Décor seulement : rien d'interactif.

## Emplacement du panneau dans une parcelle (devant l'école, côté route) : le même chez moi et chez les autres.
const PLACE_PANNEAU := Vector3(-5.0, 0.0, 11.8)
const LARGEUR_SOL := DonneesReseau.PAS_PARCELLE + 12.0


## Construit la parcelle `entree` ({p, nom, ecole, en_ligne}, ou {} si elle est libre) à l'abscisse locale `decalage_x`.
static func construire(parent: Node3D, decalage_x: float, entree: Dictionary) -> Node3D:
	var racine := Node3D.new()
	racine.position = Vector3(decalage_x, 0.0, 0.0)
	parent.add_child(racine)
	_sol(racine)
	if not entree.is_empty():
		_ecole(racine, str(entree.get("ecole", "")))
	panneau(racine, entree)
	return racine


static func _sol(racine: Node3D) -> void:
	# Mêmes couleurs que le sol de l'école : les raccords avec ma propre parcelle ne se voient pas.
	Construction.boite_solide(racine, Vector3(LARGEUR_SOL, 0.2, 140.0), Vector3(0, -0.12, 0), Color(0.45, 0.72, 0.38))
	Construction.boite(racine, Vector3(LARGEUR_SOL, 0.02, 4.0), Vector3(0, 0.0, PlanNantes.ROUTE_Z), Color(0.3, 0.31, 0.35))
	for i in 23:
		Construction.boite(racine, Vector3(1.6, 0.025, 0.15), Vector3(-56.0 + i * 5.0, 0.0, PlanNantes.ROUTE_Z), Color(0.95, 0.93, 0.85))
	Construction.boite(racine, Vector3(26.0, 0.02, 3.6), Vector3(0, 0.0, 9.8), Color(0.78, 0.76, 0.72))
	Construction.boite(racine, Vector3(LARGEUR_SOL, 0.02, 4.0), Vector3(0, 0.01, 23.8), Color(0.78, 0.76, 0.72))
	for pos: Vector3 in [Vector3(-16, 0, 11), Vector3(16, 0, 10), Vector3(-40, 0, 19), Vector3(40, 0, 10)]:
		BatimentNantes._arbre(racine, pos)


## Façade de l'école du propriétaire : ses salles au nord, l'accueil au centre.
static func _ecole(racine: Node3D, id: String) -> void:
	var ville := id if DonneesEcoles.ECOLES.has(id) else "nantes"
	var definition := DonneesEcoles.definition(ville)
	var mur := DonneesEcoles.couleur(ville, "mur")
	var bas := DonneesEcoles.couleur(ville, "bas")
	var toit := DonneesEcoles.couleur(ville, "toit")
	var largeur := PlanNantes.LARGEUR_SALLE * int(definition["nb_salles"])
	# Aile des salles (nord) et aile d'accueil (sud), avec leurs toits.
	Construction.boite_solide(racine, Vector3(largeur, PlanNantes.HAUTEUR_MUR, 10.0), Vector3(0, PlanNantes.HAUTEUR_MUR * 0.5, -5.0), mur)
	Construction.boite(racine, Vector3(largeur + 0.6, 0.3, 10.6), Vector3(0, PlanNantes.HAUTEUR_MUR + 0.15, -5.0), toit)
	Construction.boite_solide(racine, Vector3(24.0, PlanNantes.HAUTEUR_MUR, 8.0), Vector3(0, PlanNantes.HAUTEUR_MUR * 0.5, 4.0), mur)
	Construction.boite(racine, Vector3(24.1, 0.9, 8.1), Vector3(0, 0.45, 4.0), bas)
	Construction.boite(racine, Vector3(24.6, 0.3, 8.6), Vector3(0, PlanNantes.HAUTEUR_MUR + 0.15, 4.0), toit)
	# Étages au-dessus de l'accueil : un de plus à chaque niveau d'école (4 au maximum).
	var etages := mini(DonneesEcoles.ORDRE.find(ville), 4)
	for e in etages:
		var y := PlanNantes.HAUTEUR_MUR + 0.5 + e * 2.4
		Construction.boite(racine, Vector3(22.0 - e * 2.0, 2.2, 6.0), Vector3(0, y + 1.1, 4.0), mur)
		Construction.boite(racine, Vector3(22.6 - e * 2.0, 0.2, 6.4), Vector3(0, y + 2.3, 4.0), toit)
	# Porte et fenêtres côté route.
	Construction.boite(racine, Vector3(2.2, PlanNantes.HAUTEUR_PORTE, 0.1), Vector3(0, PlanNantes.HAUTEUR_PORTE * 0.5, 8.03), Palette.FOND_SOMBRE)
	for x: float in [-9.0, -6.0, -3.0, 3.0, 6.0, 9.0]:
		Construction.boite(racine, Vector3(1.4, 1.1, 0.06), Vector3(x, 1.7, 8.02), Color(0.65, 0.85, 0.95), 0.25)
	# Enseigne au-dessus de la porte.
	Construction.boite(racine, Vector3(7.0, 0.6, 0.08), Vector3(0, 2.8, 8.07), DonneesEcoles.couleur(ville, "enseigne"))
	_texte(racine, Textes.t("ecole.enseigne", {"ville": str(DonneesEcoles.ECOLES[ville]["nom"])}), Vector3(0, 2.8, 8.13), 44, Palette.FOND_SOMBRE, 0.0)


## Panneau « Parcelle de … », lisible depuis la route et depuis le trottoir. Chez moi comme chez les autres.
static func panneau(parent: Node3D, entree: Dictionary) -> Node3D:
	var p := Node3D.new()
	p.position = PLACE_PANNEAU
	parent.add_child(p)
	for x: float in [-2.2, 2.2]:
		Construction.cylindre(p, 0.06, 2.2, Vector3(x, 1.1, 0), Palette.METAL)
	Construction.boite(p, Vector3(5.2, 1.3, 0.1), Vector3(0, 1.75, 0), Palette.FOND_SOMBRE)
	var nom := str(entree.get("nom", ""))
	var titre := Textes.t("monde.parcelle", {"nom": nom}) if nom != "" else Textes.t("monde.parcelle_libre")
	var sous_titre := ""
	if nom != "":
		var ville := str(entree.get("ecole", ""))
		if not DonneesEcoles.ECOLES.has(ville):
			ville = "nantes"
		sous_titre = Textes.t("monde.ecole", {"ville": str(DonneesEcoles.ECOLES[ville]["nom"])})
		if not bool(entree.get("en_ligne", false)):
			sous_titre += " " + Textes.t("monde.absent")
	# Même texte des deux côtés du panneau.
	for face: int in [0, 1]:
		var z := 0.07 if face == 0 else -0.07
		var rotation_y := 0.0 if face == 0 else PI
		_texte(p, titre, Vector3(0, 2.05, z), 76, Palette.ACCENT, rotation_y)
		if sous_titre != "":
			_texte(p, sous_titre, Vector3(0, 1.45, z), 48, Palette.TEXTE_DOUX, rotation_y)
	return p


static func _texte(parent: Node3D, texte: String, position_locale: Vector3, taille: int, couleur: Color, rotation_y: float) -> Label3D:
	var l := Label3D.new()
	l.text = texte
	l.font = StyleJeu.police_noire
	l.font_size = taille
	l.outline_size = 14
	l.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
	l.modulate = couleur
	l.pixel_size = 0.005
	l.position = position_locale
	l.rotation.y = rotation_y
	parent.add_child(l)
	return l
