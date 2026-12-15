class_name AeroportVille
extends Node3D
## L'aéroport (en ligne) : une avenue qui part de la route est, un parking, le terminal (boutique du pilote : parachute,
## tarifs), la tour de contrôle, l'aire de stationnement où les neuf aéronefs sont en vente, et la piste nord-sud.
## Les mesures sont dans DonneesAeroport ; les aéronefs pilotables dans Aeronef.

const BETON := Color(0.5, 0.51, 0.55)
const ASPHALTE := Color(0.2, 0.21, 0.25)
const BLANC := Color(0.95, 0.95, 0.93)
const JAUNE := Color(0.98, 0.8, 0.15)
const MUR := Color(0.9, 0.9, 0.88)
const TOIT := Color(0.18, 0.3, 0.5)

var quartier: Quartier
var expositions: Dictionary = {}   # id -> {noeud, zone, etiquette}
var fret: FretAerien
var course: CourseCiel


## Pose l'aéroport dans le quartier (en ligne seulement).
static func construire(q: Quartier) -> AeroportVille:
	var a := AeroportVille.new()
	a.name = "Aeroport"
	a.quartier = q
	a.position = DonneesAeroport.vers_quartier(Vector3.ZERO)
	q.add_child(a)
	return a


func _ready() -> void:
	_avenue()
	_aire()
	_piste()
	_terminal()
	_tour()
	_manche_a_air()
	# Le décor ne bouge pas : des centaines de pièces deviennent quelques dizaines de maillages.
	FusionDecor.fusionner(self)
	_stands()
	var xm := (DonneesAeroport.TERMINAL_X1 + DonneesAeroport.TERMINAL_X2) * 0.5
	fret = FretAerien.construire(self, Vector3(xm - 5.0, 0.0, -6.0))
	course = CourseCiel.construire(self)
	CibleLargage.construire(self, Vector3(DonneesAeroport.PISTE_X + 70.0, 0.0, -90.0))


# ----- Sol -----

## Une dalle plate : de (x1, z1) à (x2, z2) à la hauteur y, d'épaisseur « e ».
func _dalle(x1: float, x2: float, z1: float, z2: float, y: float, couleur: Color, e: float = 0.05) -> void:
	Construction.boite(self, Vector3(x2 - x1, e, z2 - z1), Vector3((x1 + x2) * 0.5, y, (z1 + z2) * 0.5), couleur)


## L'avenue qui rejoint la route circulaire, le trottoir, un lampadaire tous les 40 m, et le parking devant le terminal.
func _avenue() -> void:
	var x1 := DonneesAeroport.AVENUE_DEBUT_X - DonneesAeroport.ORIGINE.x
	var x2 := DonneesAeroport.TERMINAL_X1 - 23.0
	var demi := DonneesAeroport.AVENUE_LARGEUR * 0.5
	_dalle(x1, x2, -demi - 2.0, demi + 2.0, 0.022, Color(0.78, 0.76, 0.72), 0.04)
	_dalle(x1, x2, -demi, demi, 0.03, Color(0.3, 0.31, 0.35), 0.04)
	var x := x1 + 4.0
	while x < x2 - 3.0:
		Construction.boite(self, Vector3(2.4, 0.02, 0.18), Vector3(x, 0.056, 0.0), Color(0.95, 0.93, 0.85))
		x += 6.0
	x = x1 + 20.0
	while x < x2 - 6.0:
		for s: float in [-1.0, 1.0]:
			Construction.cylindre(self, 0.07, 6.0, Vector3(x, 3.0, s * (demi + 1.0)), Palette.METAL)
			Construction.boite(self, Vector3(1.4, 0.12, 0.3), Vector3(x, 6.0, s * (demi + 1.0) - s * 0.6), Color(1.0, 0.95, 0.8), 1.0)
		x += 40.0
	# Parking : dalle plus large avec des places peintes
	_dalle(x2, DonneesAeroport.TERMINAL_X1 - 3.0, -36.0, 36.0, 0.03, Color(0.3, 0.31, 0.35), 0.04)
	var z := -34.0
	while z <= 34.0:
		for xp: float in [DonneesAeroport.TERMINAL_X1 - 3.0 - 2.6, x2 + 2.6]:
			Construction.boite(self, Vector3(5.0, 0.02, 0.12), Vector3(xp, 0.056, z), BLANC)
		z += 3.2
	# Grand panneau d'accueil
	var panneau := Node3D.new()
	panneau.position = Vector3(x1 + 14.0, 0.0, -demi - 4.5)
	add_child(panneau)
	Construction.cylindre(panneau, 0.12, 4.2, Vector3(-3.0, 2.1, 0), Palette.METAL)
	Construction.cylindre(panneau, 0.12, 4.2, Vector3(3.0, 2.1, 0), Palette.METAL)
	Construction.boite(panneau, Vector3(7.4, 2.2, 0.2), Vector3(0, 4.0, 0), Color(0.1, 0.25, 0.5))
	var t := quartier.texte_3d(panneau, Textes.t("aero.titre"), Vector3(0, 4.3, 0.13), 110, Color.WHITE, 0.0)
	t.outline_size = 0
	var t2 := quartier.texte_3d(panneau, Textes.t("aero.panneau"), Vector3(0, 3.5, 0.13), 56, Palette.ACCENT, 0.0)
	t2.outline_size = 0


## Aire de stationnement : dalle de béton, ligne jaune de roulage, repères de stands.
func _aire() -> void:
	var d := DonneesAeroport
	_dalle(d.APRON_X1, d.APRON_X2, -d.APRON_DEMI_Z, d.APRON_DEMI_Z, 0.03, BETON, 0.06)
	# Joints de dalle (un trait tous les 24 m)
	var z := -d.APRON_DEMI_Z + 24.0
	while z < d.APRON_DEMI_Z:
		Construction.boite(self, Vector3(d.APRON_X2 - d.APRON_X1, 0.01, 0.08), Vector3((d.APRON_X1 + d.APRON_X2) * 0.5, 0.065, z), BETON.darkened(0.12))
		z += 24.0
	# Ligne jaune de roulage, côté piste
	var xl := 62.0
	var zz := -d.APRON_DEMI_Z + 4.0
	while zz < d.APRON_DEMI_Z - 4.0:
		Construction.boite(self, Vector3(0.35, 0.012, 6.0), Vector3(xl, 0.065, zz + 3.0), JAUNE)
		zz += 9.0
	# Repère de chaque stand : un rectangle blanc sous l'aéronef
	var zs := DonneesAeroport.z_stands()
	for id: String in zs:
		var l: float = DonneesAeroport.ENVERGURES[id] + 3.0
		var zc: float = zs[id]
		Construction.boite(self, Vector3(0.2, 0.012, l), Vector3(d.X_STAND - 5.0, 0.066, zc), BLANC)
		Construction.boite(self, Vector3(0.2, 0.012, l), Vector3(d.X_STAND + 40.0 if id == "gros_porteur" else d.X_STAND + 8.0, 0.066, zc), BLANC)


## Piste nord-sud : asphalte, lignes de rive, axe pointillé, seuils rayés, numéros, balisage lumineux.
func _piste() -> void:
	var d := DonneesAeroport
	var x := d.PISTE_X
	var demi := d.PISTE_DEMI_LONGUEUR
	var larg := d.PISTE_LARGEUR
	_dalle(x - larg * 0.5, x + larg * 0.5, -demi, demi, 0.04, ASPHALTE, 0.07)
	for s: float in [-1.0, 1.0]:   # lignes de rive
		Construction.boite(self, Vector3(0.4, 0.012, demi * 2.0 - 16.0), Vector3(x + s * (larg * 0.5 - 1.0), 0.082, 0.0), BLANC)
	var z := -demi + 30.0
	while z < demi - 25.0:   # axe
		Construction.boite(self, Vector3(0.6, 0.012, 14.0), Vector3(x, 0.082, z), BLANC)
		z += 28.0
	for fin: float in [-1.0, 1.0]:
		for i in 8:   # seuil : huit bandes
			var bx := x - larg * 0.5 + 3.0 + i * ((larg - 6.0) / 7.0)
			Construction.boite(self, Vector3(1.4, 0.012, 14.0), Vector3(bx, 0.082, fin * (demi - 10.0)), BLANC)
		for s: float in [-1.0, 1.0]:   # zone de toucher des roues
			Construction.boite(self, Vector3(2.4, 0.012, 22.0), Vector3(x + s * 7.0, 0.082, fin * (demi - 80.0)), BLANC)
			Construction.boite(self, Vector3(2.4, 0.012, 22.0), Vector3(x + s * 5.0, 0.082, fin * (demi - 116.0)), BLANC)
		var numero := Label3D.new()
		numero.text = "18" if fin < 0.0 else "36"
		numero.font = StyleJeu.police_noire
		numero.font_size = 260
		numero.pixel_size = 0.02
		numero.outline_size = 0
		numero.modulate = BLANC
		numero.rotation_degrees = Vector3(-90.0, 0.0 if fin < 0.0 else 180.0, 0.0)
		numero.position = Vector3(x, 0.09, fin * (demi - 38.0))
		numero.shaded = true
		add_child(numero)
	# Balisage : feux de rive blancs tous les 30 m, feux de seuil verts
	z = -demi + 6.0
	while z <= demi - 5.0:
		for s: float in [-1.0, 1.0]:
			Construction.boite(self, Vector3(0.4, 0.3, 0.4), Vector3(x + s * (larg * 0.5 + 1.2), 0.15, z), Color(1.0, 0.98, 0.9), 1.4)
		z += 30.0
	for fin: float in [-1.0, 1.0]:
		for i in 6:
			Construction.boite(self, Vector3(0.5, 0.3, 0.5), Vector3(x - larg * 0.5 + 3.0 + i * ((larg - 6.0) / 5.0), 0.15, fin * (demi + 2.0)),
				Color(0.3, 1.0, 0.4), 1.6)


# ----- Terminal -----

func _terminal() -> void:
	var d := DonneesAeroport
	var x1 := d.TERMINAL_X1
	var x2 := d.TERMINAL_X2
	var dz := d.TERMINAL_DEMI_Z
	var h := 7.0
	var xm := (x1 + x2) * 0.5
	Construction.boite(self, Vector3(x2 - x1, 0.1, dz * 2.0), Vector3(xm, 0.08, 0.0), Color(0.82, 0.82, 0.8))   # sol
	# Murs nord et sud (pleins)
	for s: float in [-1.0, 1.0]:
		Construction.boite_solide(self, Vector3(x2 - x1, h, 0.5), Vector3(xm, h * 0.5, s * dz), MUR)
	# Mur ouest : deux pans de part et d'autre de la porte de 8 m, vitrage au-dessus
	for s: float in [-1.0, 1.0]:
		var l := dz - 4.0
		Construction.boite_solide(self, Vector3(0.5, h, l), Vector3(x1, h * 0.5, s * (4.0 + l * 0.5)), MUR)
	Construction.vitre(self, Vector3(0.3, h - 3.4, 8.0), Vector3(x1, 3.4 + (h - 3.4) * 0.5, 0.0))
	# Façade est (côté aire) : grande baie vitrée avec montants, porte centrale de 8 m
	for s: float in [-1.0, 1.0]:
		var l := dz - 4.0
		Construction.collision_boite(self, Vector3(0.4, h, l), Vector3(x2, h * 0.5, s * (4.0 + l * 0.5)))
		Construction.vitre(self, Vector3(0.3, h - 0.6, l), Vector3(x2, 0.3 + (h - 0.6) * 0.5, s * (4.0 + l * 0.5)))
		var z := 4.0
		while z <= dz + 0.1:
			Construction.boite(self, Vector3(0.5, h, 0.4), Vector3(x2, h * 0.5, s * z), Color(0.3, 0.33, 0.4))
			z += 6.0
	Construction.vitre(self, Vector3(0.3, h - 3.4, 8.0), Vector3(x2, 3.4 + (h - 3.4) * 0.5, 0.0))
	# Toit en débord, auvent côté aire
	Construction.toit_posable(self, Vector3(x2 - x1 + 1.0, 0.5, dz * 2.0 + 1.0), Vector3(xm, h + 0.25, 0.0), TOIT)
	Construction.boite(self, Vector3(9.0, 0.35, dz * 2.0 + 1.0), Vector3(x2 + 4.5, h - 0.4, 0.0), TOIT.lightened(0.1))
	for z: float in [-40.0, -20.0, 20.0, 40.0]:
		Construction.cylindre(self, 0.25, h - 0.4, Vector3(x2 + 8.5, (h - 0.4) * 0.5, z), Palette.METAL)
	# Auvent d'entrée côté parking, avec ses poteaux
	Construction.boite(self, Vector3(9.0, 0.35, 14.0), Vector3(x1 - 4.5, h - 0.8, 0.0), TOIT.lightened(0.1))
	for s: float in [-1.0, 1.0]:
		Construction.cylindre(self, 0.25, h - 1.0, Vector3(x1 - 8.5, (h - 1.0) * 0.5, s * 6.0), Palette.METAL)
	# Enseigne
	var t := quartier.texte_3d(self, Textes.t("aero.titre"), Vector3(x2 + 0.35, h - 1.0, 0.0), 220, Color.WHITE, PI * 0.5)
	t.outline_size = 0
	var t2 := quartier.texte_3d(self, Textes.t("aero.titre"), Vector3(x1 - 0.35, h - 1.0, 0.0), 220, Color.WHITE, -PI * 0.5)
	t2.outline_size = 0
	# Intérieur : lumière, bancs, plantes, comptoir du pilote, tableau des tarifs
	for z: float in [-32.0, -10.0, 10.0, 32.0]:
		var lampe := OmniLight3D.new()
		lampe.position = Vector3(xm, h - 1.0, z)
		lampe.omni_range = 22.0
		lampe.light_energy = 0.9
		add_child(lampe)
	for z: float in [-36.0, -28.0, 16.0, 24.0, 32.0]:
		Construction.boite_solide(self, Vector3(1.2, 0.5, 4.5), Vector3(xm + 6.0, 0.35, z), Palette.BOIS)
		Construction.boite(self, Vector3(0.3, 0.7, 4.5), Vector3(xm + 6.6, 0.8, z), Palette.BOIS)
	for z: float in [-42.0, -14.0, 14.0, 42.0]:
		Construction.cylindre(self, 0.5, 0.7, Vector3(xm - 9.0, 0.4, z), Color(0.55, 0.35, 0.25))
		Construction.sphere(self, 1.0, Vector3(xm - 9.0, 1.5, z), Palette.PLANTE)
	_tarifs(Vector3(x1 + 0.4, 3.2, -22.0))
	_comptoir(Vector3(xm - 5.0, 0.0, 22.0))


## Le tableau des tarifs sur le mur ouest : les neuf aéronefs et le parachute avec leur prix.
func _tarifs(pos: Vector3) -> void:
	Construction.boite(self, Vector3(0.15, 5.4, 16.0), pos, Color(0.08, 0.1, 0.16))
	var t := quartier.texte_3d(self, Textes.t("aero.tarifs"), pos + Vector3(0.12, 2.2, 0.0), 70, Palette.ACCENT, PI * 0.5)
	t.outline_size = 0
	var y := 1.5
	for id: String in Equilibrage.AERONEFS_ORDRE:
		var l := quartier.texte_3d(self, "%s   %s" % [Textes.t("aero." + id), FormatNombres.argent(Aviation.prix(id))],
			pos + Vector3(0.12, y, 0.0), 38, Color.WHITE, PI * 0.5)
		l.outline_size = 0
		y -= 0.39
	var p := quartier.texte_3d(self, "%s   %s" % [Textes.t("aero.parachute"), FormatNombres.argent(Equilibrage.PARACHUTE_PRIX)],
		pos + Vector3(0.12, y - 0.1, 0.0), 38, Palette.ARGENT, PI * 0.5)
	p.outline_size = 0


## Comptoir de la boutique du pilote : on y achète le parachute (maintenir [E]).
func _comptoir(pos: Vector3) -> void:
	var c := Node3D.new()
	c.position = pos
	add_child(c)
	Construction.boite_solide(c, Vector3(7.0, 1.1, 1.4), Vector3(0, 0.55, 0), Palette.BOIS)
	Construction.boite(c, Vector3(7.2, 0.1, 1.6), Vector3(0, 1.15, 0), Palette.BOIS_CLAIR)
	var t := quartier.texte_3d(c, Textes.t("aero.comptoir"), Vector3(0, 3.0, -1.2), 90, Palette.ACCENT, 0.0)
	t.outline_size = 8
	var vendeuse := Personnage.creer(c, Vector3(0, 0, 1.9), "character-female-b", c)
	vendeuse.rotation.y = PI
	vendeuse.set_meta("mobile", true)
	# Le parachute exposé : sac orange et voile
	var expose := Node3D.new()
	expose.set_meta("mobile", true)   # surligné quand on le vise
	expose.position = Vector3(-2.2, 1.2, 0.0)
	c.add_child(expose)
	Construction.boite(expose, Vector3(0.6, 0.8, 0.3), Vector3(0, 0.4, 0), Color(0.95, 0.5, 0.1))
	Construction.boite(expose, Vector3(0.1, 0.5, 0.1), Vector3(-0.2, 0.55, -0.2), Color(0.2, 0.2, 0.25))
	Construction.boite(expose, Vector3(0.1, 0.5, 0.1), Vector3(0.2, 0.55, -0.2), Color(0.2, 0.2, 0.25))
	var zone := Construction.zone_interaction(c, Vector3(5.0, 1.6, 3.0), Vector3(0, 0.9, 0.2), Textes.t("aero.parachute_action"), 1.0, expose)
	zone.verificateur = func() -> String:
		match EtatJeu.aviation.refus_parachute():
			"deja":
				return Textes.t("aero.parachute_deja")
			"argent":
				return Textes.t("bloque.argent", {"montant": FormatNombres.argent(Equilibrage.PARACHUTE_PRIX - EtatJeu.argent)})
		return ""
	zone.interaction_terminee.connect(func(_j: Node) -> void: EtatJeu.aviation.acheter_parachute())
	quartier.zones["parachute"] = zone


# ----- Tour de contrôle et manche à air -----

func _tour() -> void:
	var d := DonneesAeroport
	var p := Vector3((d.TERMINAL_X1 + d.TERMINAL_X2) * 0.5, 0.0, d.TERMINAL_DEMI_Z + 8.0)
	Construction.cylindre(self, 3.2, 26.0, p + Vector3(0, 13.0, 0), Color(0.88, 0.88, 0.86), 2.6)
	for i in 5:   # bandes rouges
		Construction.cylindre(self, 3.1 - i * 0.12, 1.2, p + Vector3(0, 4.0 + i * 4.8, 0), Color(0.85, 0.2, 0.18), 3.05 - i * 0.12)
	var cabine := p + Vector3(0, 28.0, 0)
	Construction.cylindre(self, 5.4, 0.8, cabine + Vector3(0, -1.9, 0), Color(0.3, 0.33, 0.4), 4.2)
	var vitre_cabine := Construction.vitre(self, Vector3(8.2, 3.2, 8.2), cabine)
	vitre_cabine.name = "VitreTour"
	Construction.cylindre(self, 5.8, 0.6, cabine + Vector3(0, 2.0, 0), Color(0.25, 0.28, 0.36), 5.8)
	Construction.cylindre(self, 0.1, 6.0, cabine + Vector3(0, 5.3, 0), Palette.METAL)
	Construction.sphere(self, 0.3, cabine + Vector3(0, 8.4, 0), Color(1.0, 0.2, 0.2)).material_override = Construction.materiau(Color(1.0, 0.2, 0.2), 0.5, 2.0)
	var lampe := OmniLight3D.new()
	lampe.position = cabine
	lampe.omni_range = 14.0
	lampe.light_energy = 0.7
	add_child(lampe)


func _manche_a_air() -> void:
	var p := Vector3(DonneesAeroport.PISTE_X - DonneesAeroport.PISTE_LARGEUR * 0.5 - 8.0, 0.0, -90.0)
	Construction.cylindre(self, 0.1, 7.0, p + Vector3(0, 3.5, 0), Palette.METAL)
	for i in 4:   # manche rayée, tendue vers l'est
		var c := Construction.cylindre(self, 0.65 - i * 0.1, 1.0, p + Vector3(0.55 + i * 1.0, 6.7 - i * 0.05, 0), Color(1.0, 0.45, 0.1) if i % 2 == 0 else Color.WHITE, 0.55 - i * 0.1)
		c.rotation_degrees.z = 90.0


# ----- Les aéronefs en vente -----

## Les dix appareils exposés : on les achète ici ; une fois à soi, [E] sort son exemplaire sur la piste et on y monte.
func _stands() -> void:
	var zs := DonneesAeroport.z_stands()
	for id: String in Equilibrage.AERONEFS_ORDRE:
		_exposer(id, float(zs[id]))
	EtatJeu.aviation.change.connect(_actualiser_expositions)
	_actualiser_expositions()


func _exit_tree() -> void:
	if EtatJeu.aviation != null and EtatJeu.aviation.change.is_connected(_actualiser_expositions):
		EtatJeu.aviation.change.disconnect(_actualiser_expositions)


func _exposer(id: String, z: float) -> void:
	var expo := Node3D.new()
	expo.name = "Expo_" + id
	expo.position = Vector3(DonneesAeroport.X_STAND, 0.06, z)
	expo.rotation.y = -PI * 0.5   # nez à l'est, vers la piste
	add_child(expo)
	var visuel := ModelesAeronefs.construire(expo, id)
	var e: Array = DonneesAeroport.EMPREINTES[id]
	var envergure := float(DonneesAeroport.ENVERGURES[id])
	var hauteur: float = e[1]
	var zc: float = e[3]
	Construction.collision_boite(expo, Vector3(float(e[0]), hauteur * 0.8, float(e[2])), Vector3(0, hauteur * 0.4 + 0.1, zc))
	var zone := Construction.zone_interaction(expo, Vector3(envergure, hauteur, float(e[2])), Vector3(0, hauteur * 0.5, zc), "", 1.0, visuel)
	zone.verificateur = _verifier_expo.bind(id)
	zone.interaction_terminee.connect(func(_j: Node) -> void: _sur_expo(id))
	var etiquette := Label3D.new()
	etiquette.font = StyleJeu.police_noire
	etiquette.font_size = 64
	etiquette.pixel_size = 0.006 * maxf(1.0, envergure / 14.0)
	etiquette.outline_size = 14
	etiquette.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.position = Vector3(0, hauteur + 2.2 + envergure * 0.04, zc)
	expo.add_child(etiquette)
	expositions[id] = {"noeud": expo, "zone": zone, "etiquette": etiquette}


func _actualiser_expositions() -> void:
	for id: String in expositions:
		var x: Dictionary = expositions[id]
		var zone: Interactif = x["zone"]
		var etiquette: Label3D = x["etiquette"]
		var nom := Textes.t("aero." + id)
		var a_moi := EtatJeu.aviation.possede(id)
		if a_moi:
			zone.texte_action = Textes.t("aero.sortir", {"nom": nom})
			zone.duree_maintien = 0.0
			etiquette.text = "%s\n%s" % [nom, Textes.t("aero.a_toi")]
		else:
			zone.texte_action = Textes.t("aero.acheter", {"nom": nom, "prix": FormatNombres.argent(Aviation.prix(id))})
			zone.duree_maintien = 1.0
			etiquette.text = "%s\n%s" % [nom, FormatNombres.argent(Aviation.prix(id))]
		etiquette.modulate = Palette.ARGENT if a_moi else Palette.ACCENT


func _verifier_expo(id: String) -> String:
	if EtatJeu.aviation.possede(id):
		var flotte := get_tree().get_first_node_in_group("flotte") as Flotte
		if flotte != null and not flotte.a_de_la_place(id):
			return Textes.t("vehicules.plein", {"max": Equilibrage.VEHICULES_SORTIS_MAX})
		return "" if Aeronef.actif == null else "-"
	if EtatJeu.aviation.refus(id) == "argent":
		return Textes.t("bloque.argent", {"montant": FormatNombres.argent(Aviation.prix(id) - EtatJeu.argent)})
	return ""


func _sur_expo(id: String) -> void:
	if not EtatJeu.aviation.possede(id):
		EtatJeu.aviation.acheter(id)
		return
	var flotte := get_tree().get_first_node_in_group("flotte") as Flotte
	if flotte == null:
		return
	var a := flotte.sortir_sur_piste(id)
	if a != null:
		a.monter()
