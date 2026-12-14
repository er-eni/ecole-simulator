class_name BoutiqueMobilite
extends RefCounted
## « Roule-Malin » : la boutique de la trottinette puis du chariot (maintenir [E] devant l'article).
## Présente dans toutes les villes ; en ligne, au bord de l'avenue, à gauche du croisement.

const POSITION := Vector3(-38.0, 0.0, 28.0)


static func construire(q: Quartier, pos: Vector3 = POSITION, lacet: float = 0.0) -> void:
	var b := q._poser_lieu("boutique", pos, lacet)
	var turquoise := Color(0.15, 0.6, 0.62)
	var creme := Color(0.96, 0.94, 0.88)
	Construction.boite(b, Vector3(9.0, 0.04, 5.0), Vector3(0, 0.02, 0.2), Color(0.8, 0.76, 0.7))
	Construction.boite_solide(b, Vector3(9.0, 3.4, 0.2), Vector3(0, 1.7, 2.6), creme)
	for x: float in [-4.4, 4.4]:
		Construction.boite_solide(b, Vector3(0.2, 3.4, 4.8), Vector3(x, 1.7, 0.2), creme)
	Construction.boite(b, Vector3(9.4, 0.3, 5.4), Vector3(0, 3.55, 0.2), turquoise)
	Construction.boite(b, Vector3(6.6, 0.9, 0.12), Vector3(0, 3.35, -2.65), turquoise)
	q.texte_3d(b, Textes.t("mobilite.enseigne"), Vector3(0, 3.35, -2.73), 100, Color.WHITE, PI)
	var vendeur := Personnage.creer(b, Vector3(0.0, 0, 1.6), "character-female-a", b)
	vendeur.rotation.y = PI
	var x := -2.0
	for id: String in Equilibrage.MOBILITES_ORDRE:
		_article(q, b, id, x)
		x += 4.0


static func _article(q: Quartier, b: Node3D, id: String, x: float) -> void:
	var socle := Node3D.new()
	socle.position = Vector3(x, 0, -0.6)
	b.add_child(socle)
	Construction.boite_solide(socle, Vector3(2.4, 0.25, 1.6), Vector3(0, 0.125, 0), Palette.BOIS)
	var visuel := Node3D.new()
	visuel.position = Vector3(0, 0.25, 0)
	socle.add_child(visuel)
	modele(visuel, id)
	var etiquette := q.texte_3d(socle, "%s\n%s" % [Textes.t("mobilite." + id), FormatNombres.argent(float(Equilibrage.MOBILITES[id]["prix"]))],
		Vector3(0, 2.1, 0), 30, Palette.ACCENT, PI)
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var zone := Construction.zone_interaction(socle, Vector3(2.4, 1.6, 1.8), Vector3(0, 0.9, 0),
		Textes.t("mobilite.action", {"article": Textes.t("mobilite." + id)}), 1.0, visuel)
	zone.verificateur = func() -> String:
		match EtatJeu.mobilite.refus(id):
			"deja":
				return Textes.t("mobilite.deja")
			"ordre":
				return Textes.t("mobilite.ordre")
			"argent":
				return Textes.t("bloque.argent", {"montant": FormatNombres.argent(float(Equilibrage.MOBILITES[id]["prix"]) - EtatJeu.argent)})
		return ""
	zone.interaction_terminee.connect(func(_j: Node) -> void: EtatJeu.mobilite.acheter(id))
	q.zones["mobilite_" + id] = zone


## Formes simples de la trottinette et du chariot (avant vers -z).
static func modele(parent: Node3D, id: String) -> void:
	var metal := Palette.METAL
	var sombre := Color(0.12, 0.13, 0.16)
	if id == "trottinette":
		Construction.boite(parent, Vector3(0.3, 0.06, 1.1), Vector3(0, 0.12, 0), Color(0.15, 0.6, 0.62))
		for z: float in [-0.5, 0.5]:
			var r := Construction.cylindre(parent, 0.12, 0.06, Vector3(0, 0.12, z), sombre)
			r.rotation_degrees.z = 90.0
		Construction.boite(parent, Vector3(0.06, 1.0, 0.06), Vector3(0, 0.62, -0.5), metal)
		Construction.boite(parent, Vector3(0.6, 0.05, 0.05), Vector3(0, 1.12, -0.5), sombre)
	else:
		Construction.boite(parent, Vector3(0.8, 0.05, 1.1), Vector3(0, 0.3, 0), metal)
		Construction.boite(parent, Vector3(0.8, 0.5, 0.04), Vector3(0, 0.55, -0.55), metal)
		Construction.boite(parent, Vector3(0.04, 0.5, 1.1), Vector3(-0.4, 0.55, 0), metal)
		Construction.boite(parent, Vector3(0.04, 0.5, 1.1), Vector3(0.4, 0.55, 0), metal)
		Construction.boite(parent, Vector3(0.8, 0.05, 0.05), Vector3(0, 1.0, 0.6), sombre)
		for x: float in [-0.35, 0.35]:
			for z: float in [-0.45, 0.45]:
				var r := Construction.cylindre(parent, 0.1, 0.05, Vector3(x, 0.12, z), sombre)
				r.rotation_degrees.z = 90.0
