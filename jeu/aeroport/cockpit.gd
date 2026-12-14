class_name Cockpit
extends Node3D
## Le cockpit en 3D vu depuis le siège du pilote : verrière et montants, auvent, planche de bord, console centrale,
## manche (ou volant en V) qui suit la souris, manette des gaz qui suit les gaz, palonnier et, en hélicoptère,
## collectif et cyclique. Aux dimensions d'un vrai poste de pilotage, quelle que soit la taille de l'appareil :
## l'origine est l'œil du pilote, l'avant est -Z. Les instruments (`InstrumentsVol`) s'affichent par-dessus la planche.

## Appareils qui ont un volant en V plutôt qu'un manche.
const A_VOLANT: Array[String] = ["avion_gros", "jet_moyen", "jet_gros", "gros_porteur"]
## Plage de débattement du manche (rad) et de la manette des gaz (m).
const DEBATTEMENT := 0.38
const COURSE_GAZ := 0.16

var _manche: Node3D
var _collectif: Node3D
var _manette: Node3D
var _volant: bool = false
var _helico: bool = false


static func creer(parent: Node3D, id: String, helico: bool) -> Cockpit:
	var c := Cockpit.new()
	c.name = "Cockpit"
	c._volant = A_VOLANT.has(id)
	c._helico = helico
	parent.add_child(c)
	c._construire(id)
	c.visible = false
	return c


func _construire(id: String) -> void:
	var peinture := Color(0.1, 0.11, 0.14)
	var gris := Color(0.2, 0.22, 0.27)
	var clair := Color(0.34, 0.37, 0.44)
	var chasseur := id == "chasseur"
	var ulm := id == "ulm"

	if not ulm:
		# Planche de bord : auvent, face inclinée, bandeau d'alarmes, caisson.
		var auvent := Construction.boite(self, Vector3(1.5, 0.07, 0.42), Vector3(0, -0.27, -0.98), peinture)
		auvent.rotation.x = 0.1
		var face := Construction.boite(self, Vector3(1.46, 0.5, 0.06), Vector3(0, -0.46, -0.78), gris)
		face.rotation.x = 0.35
		Construction.boite(self, Vector3(1.7, 0.5, 0.9), Vector3(0, -0.88, -0.55), peinture)
		for i in 5:
			Construction.boite(self, Vector3(0.12, 0.025, 0.02), Vector3(-0.28 + 0.14 * i, -0.215, -0.73),
				[Color(0.2, 0.8, 0.4), Color(0.95, 0.75, 0.2), Color(0.2, 0.8, 0.4), Color(0.9, 0.3, 0.25), Color(0.3, 0.6, 0.95)][i], 0.6)
		# Console centrale et pylônes latéraux.
		Construction.boite(self, Vector3(0.34, 0.2, 0.9), Vector3(0, -0.72, -0.2), gris)
		Construction.boite(self, Vector3(0.1, 0.5, 1.2), Vector3(-0.72, -0.62, -0.1), peinture)
		Construction.boite(self, Vector3(0.1, 0.5, 1.2), Vector3(0.72, -0.62, -0.1), peinture)
	else:
		# Ultra-léger : un petit tableau fixé sur la structure, le reste est à l'air libre.
		Construction.boite(self, Vector3(0.5, 0.3, 0.05), Vector3(0, -0.4, -0.7), gris).rotation.x = 0.3
		Construction.boite(self, Vector3(0.1, 0.1, 0.9), Vector3(0, -0.7, -0.3), peinture)

	# Verrière : montants avant, arceau, rails latéraux.
	var l_montant := 0.0 if ulm else 0.7
	for s: float in [-1.0, 1.0]:
		if ulm:
			var tube := Construction.boite(self, Vector3(0.035, 0.035, 1.1), Vector3(s * 0.6, 0.15, -0.55), clair)
			tube.rotation.x = -0.18
			continue
		var m := Construction.boite(self, Vector3(0.07 if not chasseur else 0.045, l_montant, 0.07), Vector3(s * 0.78, 0.3, -0.8), peinture)
		m.rotation = Vector3(0.5, 0.0, s * 0.12)
		var rail := Construction.boite(self, Vector3(0.05, 0.05, 1.5), Vector3(s * 0.88, 0.5, 0.0), peinture)
		rail.rotation.x = -0.04
		Construction.boite(self, Vector3(0.12, 0.28, 0.9), Vector3(s * 0.95, -0.2, 0.15), peinture)   # allège de la porte
	if not ulm:
		var arceau := Construction.boite(self, Vector3(1.9, 0.07, 0.1), Vector3(0, 0.62, -0.5 if not chasseur else -0.35), peinture)
		arceau.rotation.x = -0.05
		Construction.boite(self, Vector3(0.05, 0.05, 0.9), Vector3(0, 0.62, -0.9), peinture)   # traverse centrale du pare-brise
	if chasseur:
		# Collimateur : une vitre qui flotte devant les yeux, avec un réticule.
		var verre := Construction.boite(self, Vector3(0.3, 0.2, 0.01), Vector3(0, -0.02, -0.95), Color(0.3, 1.0, 0.5, 0.25), 0.4)
		verre.rotation.x = -0.25
		Construction.boite(self, Vector3(0.012, 0.012, 0.012), Vector3(0, -0.02, -0.955), Color(0.4, 1.0, 0.6), 1.5)

	# Palonnier.
	for s: float in [-1.0, 1.0]:
		Construction.boite(self, Vector3(0.14, 0.03, 0.1), Vector3(s * 0.2, -0.95, -0.75), clair)

	if _helico:
		_construire_helico(peinture, clair)
	else:
		_construire_avion(peinture, clair, gris)


func _construire_avion(peinture: Color, clair: Color, gris: Color) -> void:
	# Manche : pivot au plancher, le bras monte vers le pilote.
	_manche = Node3D.new()
	_manche.position = Vector3(0, -0.95, -0.4)
	add_child(_manche)
	if _volant:
		Construction.cylindre(_manche, 0.022, 0.42, Vector3(0, 0.21, 0.0), peinture)
		var colonne := Construction.boite(_manche, Vector3(0.04, 0.04, 0.2), Vector3(0, 0.43, -0.08), peinture)
		colonne.rotation.x = 0.0
		var roue := Node3D.new()
		roue.position = Vector3(0, 0.45, 0.02)
		roue.name = "Roue"
		_manche.add_child(roue)
		Construction.boite(roue, Vector3(0.3, 0.03, 0.03), Vector3(0, 0.03, 0), peinture)       # barre basse du V
		Construction.boite(roue, Vector3(0.03, 0.17, 0.03), Vector3(-0.15, 0.11, 0), peinture)
		Construction.boite(roue, Vector3(0.03, 0.17, 0.03), Vector3(0.15, 0.11, 0), peinture)
		Construction.boite(roue, Vector3(0.08, 0.06, 0.05), Vector3(-0.15, 0.2, 0), clair)
		Construction.boite(roue, Vector3(0.08, 0.06, 0.05), Vector3(0.15, 0.2, 0), clair)
	else:
		Construction.cylindre(_manche, 0.018, 0.7, Vector3(0, 0.35, 0.0), peinture)
		Construction.boite(_manche, Vector3(0.055, 0.13, 0.07), Vector3(0, 0.74, 0.0), peinture)   # poignée
		Construction.sphere(_manche, 0.03, Vector3(0, 0.82, -0.01), clair)
		Construction.boite(_manche, Vector3(0.03, 0.02, 0.03), Vector3(0.02, 0.78, -0.04), Color(0.9, 0.2, 0.2))   # bouton
	# Manette des gaz, à gauche, qui coulisse d'avant en arrière.
	_manette = Node3D.new()
	_manette.position = Vector3(-0.48, -0.66, -0.45)
	add_child(_manette)
	Construction.boite(_manette, Vector3(0.012, 0.05, 0.4), Vector3(0, 0.0, 0.0), Color(0.03, 0.03, 0.04))   # fente
	var levier := Node3D.new()
	levier.name = "Levier"
	_manette.add_child(levier)
	Construction.cylindre(levier, 0.012, 0.17, Vector3(0, 0.08, 0), peinture)
	Construction.sphere(levier, 0.03, Vector3(0, 0.18, 0), Color(0.8, 0.15, 0.15))
	# Volets : une manette plus petite à côté.
	Construction.boite(self, Vector3(0.05, 0.03, 0.08), Vector3(-0.4, -0.62, -0.25), gris)


func _construire_helico(peinture: Color, clair: Color) -> void:
	# Cyclique au centre.
	_manche = Node3D.new()
	_manche.position = Vector3(0, -0.95, -0.45)
	add_child(_manche)
	Construction.cylindre(_manche, 0.018, 0.65, Vector3(0, 0.33, 0.0), peinture)
	Construction.boite(_manche, Vector3(0.06, 0.12, 0.07), Vector3(0, 0.7, 0.0), peinture)
	# Collectif à gauche, levier qui bascule.
	_collectif = Node3D.new()
	_collectif.position = Vector3(-0.55, -0.78, -0.1)
	add_child(_collectif)
	Construction.cylindre(_collectif, 0.016, 0.55, Vector3(0, 0, 0.27), peinture).rotation.x = PI / 2.0
	Construction.sphere(_collectif, 0.035, Vector3(0, 0.0, 0.56), clair)


## Appelée à chaque image en vue cockpit : les commandes suivent les actions du pilote.
func actualiser(manche: Vector2, gaz: float, collectif: float, delta: float) -> void:
	var k := 1.0 - exp(-14.0 * delta)
	if _manche != null:
		_manche.rotation.x = lerpf(_manche.rotation.x, clampf(manche.y, -1.0, 1.0) * DEBATTEMENT, k)
		_manche.rotation.z = lerpf(_manche.rotation.z, clampf(-manche.x, -1.0, 1.0) * DEBATTEMENT, k)
		var roue := _manche.get_node_or_null("Roue") as Node3D
		if roue != null:
			roue.rotation.z = _manche.rotation.z * 1.8
	if _manette != null:
		var levier := _manette.get_node("Levier") as Node3D
		levier.position.z = lerpf(levier.position.z, COURSE_GAZ - gaz * 2.0 * COURSE_GAZ, k)
	if _collectif != null:
		_collectif.rotation.x = lerpf(_collectif.rotation.x, -collectif * 0.35, k)
