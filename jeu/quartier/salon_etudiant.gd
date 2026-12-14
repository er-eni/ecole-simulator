class_name SalonEtudiant
extends RefCounted
## Le salon étudiant : un hall ouvert sur la route, les stands des autres écoles sur les côtés et le nôtre au fond,
## au bout du tapis rouge. À la borne du stand, maintenir [E] pour payer l'emplacement : les arrivées d'étudiants sont
## multipliées un moment (EvenementsEcole.acheter_stand). Une explication animée s'ouvre à la première visite.
## Présent en ligne seulement (au bord du boulevard nord, juste après le carrefour). Ce qui bouge : SalonVivant.

const LARGEUR := 32.0
const PROFONDEUR := 22.0
const HAUTEUR := 8.0
const MUR := Color(0.94, 0.93, 0.9)
const BLEU := Color(0.13, 0.2, 0.45)
const ROUGE := Color(0.78, 0.12, 0.18)
const OR := Color(1.0, 0.82, 0.25)
## Borne de paiement, au bout du tapis rouge.
const BORNE := Vector3(0.0, 0.0, 13.6)


static func construire(q: Quartier, pos: Vector3, lacet: float) -> void:
	var b := q._poser_lieu("salon_etudiant", pos, lacet)
	var decor := Node3D.new()
	b.add_child(decor)
	_hall(q, b, decor)
	_stands_voisins(q, b, decor)
	var vivant := _notre_stand(q, b, decor)
	_panneau_aide(q, b, decor, vivant)
	FusionDecor.fusionner(decor)


## Sol, murs, façade vitrée, toit et enseigne.
static func _hall(q: Quartier, b: Node3D, decor: Node3D) -> void:
	var milieu := PROFONDEUR * 0.5 - 2.0
	# Parvis jusqu'au trottoir de la route.
	Construction.boite(decor, Vector3(LARGEUR, 0.035, 3.2), Vector3(0, 0.02, -3.4), Color(0.78, 0.76, 0.72))
	Construction.boite(decor, Vector3(LARGEUR, 0.06, PROFONDEUR), Vector3(0, 0.03, milieu), Color(0.55, 0.6, 0.72))
	# Le tapis rouge guide de l'entrée jusqu'à la borne.
	Construction.boite(decor, Vector3(3.6, 0.02, 18.0), Vector3(0, 0.07, 6.0), ROUGE)
	for x: float in [-1.9, 1.9]:
		Construction.boite(decor, Vector3(0.14, 0.03, 18.0), Vector3(x, 0.075, 6.0), OR)
	Construction.boite_solide(decor, Vector3(LARGEUR, HAUTEUR, 0.3), Vector3(0, HAUTEUR * 0.5, PROFONDEUR - 2.0), MUR)
	for x: float in [-LARGEUR * 0.5, LARGEUR * 0.5]:
		Construction.boite_solide(decor, Vector3(0.3, HAUTEUR, PROFONDEUR), Vector3(x, HAUTEUR * 0.5, milieu), MUR)
	# Façade : deux grandes vitrines de chaque côté d'une entrée de 14 m.
	for cote: float in [-1.0, 1.0]:
		var x := cote * 11.5
		Construction.boite(decor, Vector3(9.0, 0.6, 0.3), Vector3(x, 0.3, -2.0), BLEU)
		Construction.vitre(decor, Vector3(9.0, 4.6, 0.06), Vector3(x, 2.9, -2.0))
		Construction.collision_boite(decor, Vector3(9.0, 5.2, 0.3), Vector3(x, 2.6, -2.0))
		for dx: float in [-4.5, -1.5, 1.5, 4.5]:
			Construction.boite(decor, Vector3(0.14, 4.6, 0.2), Vector3(x + dx, 2.9, -2.0), BLEU)
		Construction.boite_solide(decor, Vector3(0.7, 5.2, 0.7), Vector3(cote * 7.0, 2.6, -2.1), OR)
	Construction.boite(decor, Vector3(LARGEUR + 0.3, HAUTEUR - 5.2, 0.4), Vector3(0, (HAUTEUR + 5.2) * 0.5, -2.0), BLEU)
	q.texte_3d(b, Textes.t("salon_etudiant.enseigne"), Vector3(0, 7.0, -2.25), 230, OR, PI)
	q.texte_3d(b, Textes.t("salon_etudiant.slogan", {"facteur": roundi(Equilibrage.SALON_FACTEUR)}),
		Vector3(0, 5.8, -2.25), 80, Color.WHITE, PI)
	# Toit plat clair et fanions.
	Construction.boite(decor, Vector3(LARGEUR + 1.0, 0.3, PROFONDEUR + 1.0), Vector3(0, HAUTEUR + 0.15, milieu), MUR, 0.3)
	Construction.boite(decor, Vector3(LARGEUR + 1.3, 0.5, 0.2), Vector3(0, HAUTEUR + 0.2, -2.55), OR)
	var teintes: Array[Color] = [ROUGE, OR, Color(0.2, 0.7, 0.45), Color(0.25, 0.55, 0.95)]
	for i in 32:
		var fanion := Construction.boite(decor, Vector3(0.45, 0.45, 0.04), Vector3(-15.5 + i, 5.0, -2.3), teintes[i % teintes.size()])
		fanion.rotation.z = PI * 0.25
	for x: float in [-9.0, 0.0, 9.0]:
		for z: float in [3.0, 12.0]:
			var lampe := OmniLight3D.new()
			lampe.position = Vector3(x, HAUTEUR - 1.5, z)
			lampe.omni_range = 13.0
			lampe.light_energy = 0.8 * Ambiance.facteur_rendu()
			lampe.light_color = Ambiance.LAMPE
			b.add_child(lampe)
			Construction.boite(decor, Vector3(1.6, 0.12, 0.5), Vector3(x, HAUTEUR - 0.06, z), Color(1.0, 0.96, 0.85), 1.2)


## Les six autres écoles, trois de chaque côté, tournées vers l'allée.
static func _stands_voisins(q: Quartier, b: Node3D, decor: Node3D) -> void:
	var villes: Array[String] = []
	for ville: String in DonneesEcoles.ORDRE:
		if ville != EtatJeu.ecole_actuelle:
			villes.append(ville)
	for i in mini(villes.size(), 6):
		var cote := -1.0 if i < 3 else 1.0
		var z := 2.5 + (i % 3) * 6.0
		var couleur := DonneesEcoles.couleur(villes[i], "enseigne")
		var nom := str(DonneesEcoles.ECOLES[villes[i]]["nom"])
		Construction.boite(decor, Vector3(5.6, 0.02, 4.8), Vector3(cote * 12.6, 0.07, z), couleur.darkened(0.35))
		Construction.boite_solide(decor, Vector3(0.9, 1.0, 3.0), Vector3(cote * 10.4, 0.5, z), Palette.BOIS)
		Construction.boite(decor, Vector3(1.0, 0.06, 3.1), Vector3(cote * 10.4, 1.03, z), couleur)
		# Panneau du fond avec le nom, et quelques brochures sur la table.
		Construction.boite(decor, Vector3(0.12, 3.2, 4.4), Vector3(cote * 15.7, 2.2, z), couleur)
		q.texte_3d(b, nom, Vector3(cote * 15.6, 3.0, z), 110, Color.WHITE, -cote * PI * 0.5)
		for k in 4:
			Construction.boite(decor, Vector3(0.3, 0.03, 0.22), Vector3(cote * 10.4, 1.08, z - 1.0 + k * 0.65), Color.WHITE)
		var hote := Personnage.creer(b, Vector3(cote * 11.6, 0.0, z), "", b)
		hote.rotation.y = -cote * PI * 0.5


## Notre stand au fond : estrade, comptoir, mode d'emploi en trois étapes et borne de paiement.
static func _notre_stand(q: Quartier, b: Node3D, decor: Node3D) -> SalonVivant:
	Construction.boite(decor, Vector3(11.0, 0.03, 5.6), Vector3(0, 0.075, 16.8), Palette.ACCENT.darkened(0.25))
	Construction.boite_solide(decor, Vector3(4.6, 1.05, 0.9), Vector3(0, 0.52, 16.4), Palette.BOIS)
	Construction.boite(decor, Vector3(4.8, 0.08, 1.05), Vector3(0, 1.08, 16.4), Palette.ACCENT)
	Construction.boite(decor, Vector3(12.0, 4.4, 0.2), Vector3(0, 4.8, 19.6), BLEU)
	q.texte_3d(b, Textes.t("salon_etudiant.notre_stand"), Vector3(0, 6.4, 19.45), 150, OR, PI)
	for i in 3:
		var x := 3.9 - i * 3.9   # vu depuis l'entrée, la gauche est du côté des x positifs
		Construction.boite(decor, Vector3(3.4, 2.4, 0.06), Vector3(x, 4.35, 19.46), MUR)
		q.texte_3d(b, str(i + 1), Vector3(x, 5.1, 19.4), 150, ROUGE, PI)
		var etape := q.texte_3d(b, Textes.t("salon_etudiant.etape_%d" % (i + 1), {"facteur": roundi(Equilibrage.SALON_FACTEUR)}),
			Vector3(x, 4.0, 19.4), 56, Color.WHITE, PI)
		etape.outline_size = 20
	for x: float in [-1.0, 1.0]:
		var hote := Personnage.creer(b, Vector3(x, 0.0, 17.4), "", b)
		hote.rotation.y = PI
	# La borne : un pied, un écran penché et un socle doré.
	Construction.boite(decor, Vector3(1.0, 0.1, 0.8), BORNE + Vector3(0, 0.1, 0), OR)
	Construction.boite_solide(decor, Vector3(0.3, 1.0, 0.25), BORNE + Vector3(0, 0.6, 0), BLEU)
	var ecran := Construction.boite(b, Vector3(0.9, 0.6, 0.1), BORNE + Vector3(0, 1.3, 0), Color(0.2, 0.9, 0.6), 1.0)
	ecran.rotation.x = 0.35

	var vivant := SalonVivant.new()
	vivant.ecran = ecran
	b.add_child(vivant)
	vivant.installer(q)
	var zone := Construction.zone_interaction(b, Vector3(1.6, 1.9, 1.2), BORNE + Vector3(0, 0.95, 0),
		Textes.t("salon_etudiant.action"), 1.5, null)
	zone.verificateur = func() -> String:
		var ev := EtatJeu.ecole().evenements
		if ev.salon_actif():
			return Textes.t("salon_etudiant.actif", {"secondes": ceili(ev.salon_restant)})
		if ev.salon_recharge > 0.0:
			return Textes.t("salon_etudiant.recharge", {"secondes": ceili(ev.salon_recharge)})
		var manque := ev.prix_stand() - EtatJeu.argent
		return Textes.t("bloque.argent", {"montant": FormatNombres.argent(manque)}) if manque > 0.0 else ""
	zone.interaction_terminee.connect(func(_j: Node) -> void: EtatJeu.ecole().evenements.acheter_stand())
	q.zones["salon_etudiant"] = zone
	return vivant


## À l'entrée : un panneau pour revoir l'explication.
static func _panneau_aide(q: Quartier, b: Node3D, decor: Node3D, vivant: SalonVivant) -> void:
	var p := Vector3(4.6, 0.0, 0.6)
	Construction.boite_solide(decor, Vector3(0.14, 1.0, 0.14), p + Vector3(0, 0.5, 0), BLEU)
	Construction.boite(decor, Vector3(2.6, 1.3, 0.12), p + Vector3(0, 1.65, 0), BLEU)
	q.texte_3d(b, Textes.t("salon_etudiant.panneau"), p + Vector3(0, 1.65, -0.09), 60, OR, PI)
	var zone := Construction.zone_interaction(b, Vector3(2.6, 2.2, 0.6), p + Vector3(0, 1.3, 0),
		Textes.t("salon_etudiant.revoir"), 0.0, null)
	zone.interaction_terminee.connect(func(_j: Node) -> void: vivant.expliquer())
