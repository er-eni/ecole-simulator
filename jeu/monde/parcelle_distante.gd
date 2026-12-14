class_name ParcelleDistante
extends RefCounted
## Le décor d'une parcelle qui n'est pas la mienne : pelouse, route, façade de l'école de son propriétaire
## (taille et couleurs selon son niveau) et panneau « Parcelle de … ». Vue de loin, l'école n'est qu'une façade
## fermée (la « silhouette ») ; VisitesEcoles la remplace par la vraie école quand on s'approche à pied.

## Emplacement du panneau dans une parcelle (devant l'école, côté route) : le même chez moi et chez les autres.
const PLACE_PANNEAU := Vector3(-5.0, 0.0, 11.8)


## Construit la parcelle n° `parcelle` (`entree` : {p, nom, ecole, en_ligne}, ou {} si elle est libre) à sa place sur le cercle
## de la carte, façade tournée vers le centre.
static func construire(parent: Node3D, parcelle: int, entree: Dictionary) -> Node3D:
	var racine := Node3D.new()
	racine.position = MondeJeu.place_parcelle(parcelle)
	racine.rotation.y = MondeJeu.lacet_parcelle(parcelle)
	parent.add_child(racine)
	var silhouette := Node3D.new()
	silhouette.name = "Silhouette"
	racine.add_child(silhouette)
	_sol(silhouette)
	if not entree.is_empty():
		_ecole(silhouette, str(entree.get("ecole", "")))
	# Tout ce décor est fixe : un maillage par couleur au lieu de centaines de pièces.
	FusionDecor.fusionner(silhouette)
	# Le lac reste visible même quand la façade laisse la place à la vraie école (visite).
	if bool(entree.get("lac", false)):
		var ville := str(entree.get("ecole", ""))
		if not DonneesEcoles.ECOLES.has(ville):
			ville = "nantes"
		LacEcole.construire(racine, (DonneesEcoles.definition(ville)["salles"] as Array).size())
	panneau(racine, entree).name = "Panneau"
	return racine


## Montre ou retire la façade fermée (avec ses murs pleins).
static func montrer_silhouette(racine: Node3D, visible: bool) -> void:
	var silhouette := racine.get_node("Silhouette") as Node3D
	silhouette.visible = visible
	silhouette.process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED


## Le propriétaire est arrivé ou parti : seul le panneau change.
static func changer_panneau(racine: Node3D, entree: Dictionary) -> void:
	var ancien := racine.get_node_or_null("Panneau")
	if ancien != null:
		ancien.free()
	panneau(racine, entree).name = "Panneau"


static func _sol(racine: Node3D) -> void:
	# Le sol et la route sont ceux de la carte ronde (MondeRond) : ici, seulement le trottoir et les arbres.
	Construction.boite(racine, Vector3(PlanNantes.X_BORD * 2.0 + 2.0, 0.02, 3.6), Vector3(0, 0.0, 9.8), Color(0.78, 0.76, 0.72))
	for pos: Vector3 in [Vector3(-19.5, 0, 11), Vector3(19.5, 0, 10)]:
		BatimentNantes._arbre(racine, pos)


## L'école du propriétaire vue de l'extérieur : même forme en U que la sienne, portes closes.
static func _ecole(racine: Node3D, id: String) -> void:
	var ville := id if DonneesEcoles.ECOLES.has(id) else "nantes"
	var definition := DonneesEcoles.definition(ville)
	var nb: int = (definition["salles"] as Array).size()
	var mur := DonneesEcoles.couleur(ville, "mur")
	var bas := DonneesEcoles.couleur(ville, "bas")
	var haut := PlanNantes.HAUTEUR_MUR
	var emprises := PlanNantes.emprises(nb, bool(definition["bureau"]))
	for i in emprises.size():
		var r := emprises[i]
		var centre := Vector3(r.get_center().x, 0, r.get_center().y)
		Construction.boite_solide(racine, Vector3(r.size.x, haut, r.size.y), centre + Vector3(0, haut * 0.5, 0), mur)
		Construction.boite(racine, Vector3(r.size.x + 0.08, 0.9, r.size.y + 0.08), centre + Vector3(0, 0.45, 0), bas)
		Construction.boite(racine, Vector3(r.size.x + 0.3, 0.45, r.size.y + 0.3), centre + Vector3(0, haut + 0.225 + i * 0.002, 0), FacadeEcole.CADRE)
	# Porte d'entrée et vitrages côté cour
	var facade := PlanNantes.recul(nb) + PlanNantes.PROFONDEUR_ACCUEIL
	Construction.boite(racine, Vector3(2.4, PlanNantes.HAUTEUR_PORTE, 0.1), Vector3(0, PlanNantes.HAUTEUR_PORTE * 0.5, facade + 0.03), Palette.FOND_SOMBRE)
	for x: float in [-8.0, 8.0]:
		if x > 0.0 or bool(definition["bureau"]):
			FacadeEcole.vitrage(racine, x, 5.0, facade + 0.06, 1.1, 2.5, true)
	for cote: int in [-1, 1]:
		var n := PlanNantes.salles_aile(nb, cote)
		if n == 0:
			continue
		Construction.boite(racine, Vector3(PlanNantes.LARGEUR_PORTE_AILE, PlanNantes.HAUTEUR_PORTE, 0.1),
			Vector3(cote * PlanNantes.X_COULOIR_AILE, PlanNantes.HAUTEUR_PORTE * 0.5, PlanNantes.recul(nb) + PlanNantes.LARGEUR_SALLE * n + 0.03),
			Palette.FOND_SOMBRE)
	FacadeEcole.construire(racine, ville)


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
