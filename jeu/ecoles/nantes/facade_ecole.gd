class_name FacadeEcole
extends RefCounted
## Architecture extérieure des écoles en U : étages en décor au-dessus du rez-de-chaussée, atrium
## vitré, auvent, enseigne et portes au bout des ailes. Sert à mon école comme aux parcelles des
## autres joueurs : tout se calcule à partir de la ville, sans toucher à PlanNantes.configurer().

const ETAGE := 2.7
## Dessus de la toiture du rez-de-chaussée.
const BASE := 3.65
const BLANC := Color(0.9, 0.88, 0.83)
const BOIS := Color(0.66, 0.42, 0.24)
const CADRE := Color(0.16, 0.18, 0.22)
const VERDURE := Color(0.3, 0.55, 0.28)

# Nombre d'étages de chaque partie, ville après ville (dans l'ordre de DonneesEcoles.ORDRE).
const ETAGES_ATRIUM: Array[int] = [1, 1, 2, 2, 3, 3, 4]
const ETAGES_ACCUEIL: Array[int] = [0, 0, 0, 1, 1, 1, 2]
const ETAGES_ANGLES: Array[int] = [0, 0, 1, 1, 2, 2, 3]
const ETAGES_AILES: Array[int] = [0, 0, 1, 1, 1, 2, 2]
## À partir de cette ville, le pavillon qui termine une aile a un étage de plus.
const RANG_PAVILLONS := 3


## `partie` : -1 = tout ; 0 = salles d'angle et accueil, 1 = les ailes, 2 = atrium, auvent et enseigne (pour répartir le
## travail sur plusieurs images, voir BatimentNantes.phases).
static func construire(r: Node3D, ville: String, partie: int = -1) -> void:
	var definition := DonneesEcoles.definition(ville)
	var rang := maxi(DonneesEcoles.ORDRE.find(ville), 0)
	var nb: int = (definition["salles"] as Array).size()
	var avec_bureau := bool(definition["bureau"])
	var accent := DonneesEcoles.couleur(ville, "bas")
	var h := PlanNantes.recul(nb)
	var facade := h + PlanNantes.PROFONDEUR_ACCUEIL
	var fond_couloir := h - PlanNantes.LARGEUR_COULOIR
	var largeur_angle := PlanNantes.LARGEUR_SALLE

	if partie == -1 or partie == 0:
		# Salles d'angle
		for cote: float in [-1.0, 1.0]:
			var cx := cote * (PlanNantes.bord_fond(nb) - largeur_angle * 0.5)
			_volume(r, Rect2(cx - largeur_angle * 0.5, fond_couloir - PlanNantes.PROFONDEUR_SALLE, largeur_angle,
				PlanNantes.PROFONDEUR_SALLE), ETAGES_ANGLES[rang], BOIS, accent)
		# De part et d'autre de l'atrium : au-dessus du bureau et de la salle de pause
		if avec_bureau:
			_volume(r, Rect2(-PlanNantes.X_AILE, h, 7.0, 7.8), ETAGES_ACCUEIL[rang], BLANC, accent)
		_volume(r, Rect2(5.0, h, 7.0, 7.8), ETAGES_ACCUEIL[rang], BLANC, accent)
	# Les ailes : un pavillon par salle, enduit blanc et bois en alternance
	for cote: int in ([] if partie == 0 or partie == 2 else [-1, 1]):
		var n := PlanNantes.salles_aile(nb, cote)
		var x := -PlanNantes.X_BORD if cote < 0 else PlanNantes.X_COUR
		for k in n:
			var dernier := k == n - 1 and rang >= RANG_PAVILLONS
			_volume(r, Rect2(x, h + PlanNantes.LARGEUR_SALLE * k, PlanNantes.X_BORD - PlanNantes.X_COUR, PlanNantes.LARGEUR_SALLE),
				ETAGES_AILES[rang] + (1 if dernier else 0), BOIS if dernier or k % 2 == 1 else BLANC, accent)
		if n > 0:
			_porte_aile(r, Vector3(cote * PlanNantes.X_COULOIR_AILE, 0, h + PlanNantes.LARGEUR_SALLE * n), accent)

	if partie == -1 or partie == 2:
		_atrium(r, h, ETAGES_ATRIUM[rang], accent)
		_auvent(r, facade)
		_enseigne(r, facade, ville)


## Un volume d'étages : bandeaux vitrés sur les quatre faces, brise-soleil, acrotère et toit planté.
## Sans étage, seul le toit planté est posé sur le rez-de-chaussée.
static func _volume(r: Node3D, emprise: Rect2, etages: int, mur: Color, accent: Color) -> void:
	var centre := Vector3(emprise.get_center().x, 0, emprise.get_center().y)
	var l := emprise.size.x
	var p := emprise.size.y
	var sommet := BASE + etages * ETAGE
	if etages > 0:
		_interieur_etages(r, centre, l, p, etages, mur)
		for face in 4:
			var f := _face(r, centre, l, p, face)
			var large := l if face % 2 == 0 else p
			for e in etages:
				var y := BASE + e * ETAGE
				# Le mur est percé derrière le vitrage : on voit à travers les étages.
				var trous: Array[Rect2] = [Rect2(-(large - 1.0) * 0.5, y + 0.7, large - 1.0, 1.4)]
				Construction.mur_perce(f, -large * 0.5, large * 0.5, y, y + ETAGE, 0.14, trous, mur, -0.07)
				vitrage(f, 0.0, large - 1.0, 0.02, y + 0.7, y + 2.1)
				Construction.boite(f, Vector3(large - 0.6, 0.08, 0.4), Vector3(0, y + 2.3, 0.2), accent)
		Construction.boite(r, Vector3(l + 0.25, 0.3, p + 0.25), centre + Vector3(0, sommet + 0.15, 0), CADRE)
	var toit := sommet + (0.34 if etages > 0 else 0.07)
	Construction.toit_posable(r, Vector3(l - 0.9, 0.12, p - 0.9), centre + Vector3(0, toit, 0), VERDURE)


## Ce qu'on aperçoit par les fenêtres des étages : planchers, plafonds, plafonniers allumés et tables.
static func _interieur_etages(r: Node3D, centre: Vector3, l: float, p: float, etages: int, mur: Color) -> void:
	var long_x := l >= p
	var longueur := maxf(l, p)
	var recul := (p if long_x else l) * 0.5 - 1.2
	var nb := maxi(int(longueur / 3.5), 1)
	for e in etages:
		var y := BASE + e * ETAGE
		Construction.boite(r, Vector3(l - 0.3, 0.12, p - 0.3), centre + Vector3(0, y + 0.06, 0), mur.darkened(0.45))
		Construction.boite(r, Vector3(l - 0.3, 0.04, p - 0.3), centre + Vector3(0, y + ETAGE - 0.04, 0), BLANC, 0.35)
		for i in nb:
			var t := -longueur * 0.5 + (i + 0.5) * longueur / nb
			var axe := Vector3(t, 0, 0) if long_x else Vector3(0, 0, t)
			Construction.boite(r, Vector3(1.4, 0.05, 0.35), centre + axe + Vector3(0, y + ETAGE - 0.09, 0), Color(1.0, 0.93, 0.8), 1.3)
			for cote: float in [-1.0, 1.0]:
				var ecart := Vector3(0, 0, cote * recul) if long_x else Vector3(cote * recul, 0, 0)
				Construction.boite(r, Vector3(1.2, 0.75, 0.6), centre + axe + ecart + Vector3(0, y + 0.5, 0), BOIS)


## Un nœud posé au milieu d'une face (0 sud, 1 est, 2 nord, 3 ouest), son axe z vers l'extérieur.
static func _face(r: Node3D, centre: Vector3, l: float, p: float, face: int) -> Node3D:
	var f := Node3D.new()
	f.rotation.y = face * PI * 0.5
	var recul := (p if face % 2 == 0 else l) * 0.5
	f.position = centre + Vector3(0, 0, recul).rotated(Vector3.UP, f.rotation.y)
	r.add_child(f)
	return f


## Vitrage à cadres sombres, face à +z. « plein » : posé sur un mur (la vitre simule alors une pièce derrière).
static func vitrage(r: Node3D, cx: float, l: float, z: float, y1: float, y2: float, plein: bool = false) -> void:
	var cy := (y1 + y2) * 0.5
	Construction.vitre(r, Vector3(l, y2 - y1, 0.04), Vector3(cx, cy, z), plein)
	var travees := maxi(roundi(l / 2.0), 1)
	for i in travees + 1:
		Construction.boite(r, Vector3(0.08, y2 - y1, 0.06), Vector3(cx - l * 0.5 + i * l / travees, cy, z + 0.04), CADRE)
	for y: float in [y1, y2]:
		Construction.boite(r, Vector3(l + 0.08, 0.08, 0.1), Vector3(cx, y, z + 0.04), CADRE)


## Le hall : une verrière plus haute que le reste, vitrée devant et derrière, encadrée de deux lames de couleur.
static func _atrium(r: Node3D, h: float, etages: int, accent: Color) -> void:
	var l := 10.0
	var p := PlanNantes.PROFONDEUR_ACCUEIL - 0.4
	var sommet := BASE + etages * ETAGE + 0.7
	var centre := Vector3(0, 0, h + 0.2 + p * 0.5)
	var avant := h + 0.2 + p
	for cote: float in [-1.0, 1.0]:
		Construction.boite(r, Vector3(0.15, sommet - BASE, p), centre + Vector3(cote * (l * 0.5 - 0.075), (BASE + sommet) * 0.5, 0), BLANC)
	for sens: float in [1.0, -1.0]:
		var f := Node3D.new()
		f.position = centre + Vector3(0, 0, sens * (p * 0.5 - 0.07))
		f.rotation.y = 0.0 if sens > 0.0 else PI
		r.add_child(f)
		var trous: Array[Rect2] = [Rect2(-(l - 0.8) * 0.5, BASE + 0.9, l - 0.8, sommet - BASE - 1.3)]
		Construction.mur_perce(f, -l * 0.5, l * 0.5, BASE, sommet, 0.14, trous, BLANC)
		vitrage(f, 0.0, l - 0.8, 0.07, BASE + 0.9, sommet - 0.4)
		for e in range(1, etages):
			Construction.boite(f, Vector3(l - 0.8, 0.14, 0.12), Vector3(0, BASE + 0.4 + e * ETAGE, 0.14), CADRE)
	# Plancher, mezzanines au fond et suspensions, visibles par la verrière
	Construction.boite(r, Vector3(l - 0.3, 0.12, p - 0.3), centre + Vector3(0, BASE + 0.06, 0), BOIS)
	for e in range(1, etages):
		Construction.boite(r, Vector3(l - 0.3, 0.14, p * 0.35), centre + Vector3(0, BASE + e * ETAGE + 0.3, -p * 0.3), BLANC)
	for i in 3:
		var bas_lampe := sommet - 1.1 - 0.4 * (i % 2)
		Construction.boite(r, Vector3(0.03, sommet - bas_lampe, 0.03), centre + Vector3(-2.5 + i * 2.5, (sommet + bas_lampe) * 0.5, 0), CADRE)
		Construction.boite(r, Vector3(0.5, 0.3, 0.5), centre + Vector3(-2.5 + i * 2.5, bas_lampe, 0), Color(1.0, 0.9, 0.65), 1.4)
	for cote: float in [-1.0, 1.0]:
		Construction.boite(r, Vector3(0.4, sommet - BASE + 0.5, 1.0), Vector3(cote * l * 0.5, (BASE + sommet) * 0.5 + 0.25, avant - 0.2), accent)
	Construction.boite(r, Vector3(l + 0.8, 0.35, p + 0.8), centre + Vector3(0, sommet + 0.15, 0), CADRE)

## Auvent bois et métal devant l'entrée.
static func _auvent(r: Node3D, facade: float) -> void:
	Construction.boite(r, Vector3(6.2, 0.2, 2.4), Vector3(0, 3.3, facade + 1.2), CADRE)
	Construction.boite(r, Vector3(5.9, 0.06, 2.2), Vector3(0, 3.18, facade + 1.15), BOIS)
	for x: float in [-2.8, 2.8]:
		Construction.cylindre(r, 0.09, 3.2, Vector3(x, 1.6, facade + 2.2), CADRE)


## Le nom de l'école, posé sur le bord de l'auvent : lisible depuis la route.
static func _enseigne(r: Node3D, facade: float, ville: String) -> void:
	Construction.boite(r, Vector3(7.4, 0.85, 0.12), Vector3(0, 3.85, facade + 2.36), CADRE)
	var l := Label3D.new()
	l.text = Textes.t("ecole.enseigne", {"ville": str(DonneesEcoles.ECOLES.get(ville, DonneesEcoles.ECOLES["nantes"])["nom"])})
	l.font = StyleJeu.police_noire
	l.font_size = 96
	l.outline_size = 14
	l.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
	l.modulate = DonneesEcoles.couleur(ville, "enseigne")
	l.pixel_size = 0.005
	l.double_sided = false
	l.position = Vector3(0, 3.85, facade + 2.44)
	r.add_child(l)
	# Un long nom est resserré pour tenir sur le bandeau.
	var largeur := l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, l.font_size).x * l.pixel_size
	if largeur > 7.0:
		l.pixel_size *= 7.0 / largeur


## Encadrement et petit auvent de la porte au bout d'une aile.
static func _porte_aile(r: Node3D, porte: Vector3, accent: Color) -> void:
	var demi := PlanNantes.LARGEUR_PORTE_AILE * 0.5
	for cote: float in [-1.0, 1.0]:
		Construction.boite(r, Vector3(0.14, PlanNantes.HAUTEUR_PORTE, 0.32), porte + Vector3(cote * (demi + 0.05), PlanNantes.HAUTEUR_PORTE * 0.5, 0), accent)
	Construction.boite(r, Vector3(PlanNantes.LARGEUR_PORTE_AILE + 0.9, 0.16, 1.3), porte + Vector3(0, 2.6, 0.65), CADRE)
