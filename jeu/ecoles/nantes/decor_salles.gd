class_name DecorSalles
extends RefCounted
## Décoration intérieure (visuelle, sans règle) : tapis, bibliothèque, affiches et plantes dans les salles ; tapis,
## canapé, bibliothèque et plantes dans le hall. Les couleurs viennent du thème choisi (DonneesDecor).
## Rien ne gêne les allées ni ne recouvre le mobilier fixe (BatimentNantes) ou le confort (DecorAmeliorations).

## Dessus des revêtements de sol du hall : un tapis posé plus bas est invisible.
const SOL_HALL := 0.03
## Dessus du sol des salles de classe.
const SOL_SALLE := 0.01
## Plantes du hall (x, recul depuis le fond de l'accueil) : le thème en pose un nombre différent.
const PLANTES_HALL: Array[Vector2] = [Vector2(-2.2, 7.45), Vector2(2.2, 7.45), Vector2(4.45, 6.4), Vector2(4.45, 2.3)]


static func construire(parent: Node3D, theme: String) -> Node3D:
	var n := Node3D.new()
	n.name = "DecorSalles"
	parent.add_child(n)
	var def: Dictionary = DonneesDecor.THEMES.get(theme, DonneesDecor.THEMES["classique"])
	var affiches: Array = def["affiches"]
	for s in PlanNantes.SALLES.size():
		var repere := Node3D.new()
		repere.transform = PlanNantes.SALLES[s]
		n.add_child(repere)
		var cote := signf(PlanNantes.PORTES[s])   # côté de la porte
		# Bibliothèque contre le mur opposé à la porte, face à la salle.
		Modeles.meuble(repere, "bookcaseOpen", Vector3(-cote * 5.62, 0, -1.6), -cote * 90.0, 2.2)
		# Tapis devant le tableau : le thème se voit dans chaque salle.
		Construction.boite(repere, Vector3(4.6, 0.016, 1.2), Vector3(0, SOL_SALLE + 0.008, -2.65), def["tapis"])
		# Affiches sur le mur du côté de la porte et sur celui d'en face.
		for i in 3:
			var couleur: Color = affiches[(i + s) % affiches.size()]
			Construction.boite(repere, Vector3(0.04, 0.8, 0.6), Vector3(cote * 5.9, 1.9, -1.9 + i * 1.3), couleur)
			Construction.boite(repere, Vector3(0.05, 0.86, 0.66), Vector3(cote * 5.92, 1.9, -1.9 + i * 1.3), Color(0.15, 0.15, 0.18))
		# Plantes au fond (en plus de celles du confort) selon le thème.
		for k in int(def["plantes"]):
			Modeles.meuble(repere, "plantSmall2", Vector3(-cote * 5.4, 0, 2.9 - k * 0.75), 0.0, 2.0)
	# Hall : tapis entre le comptoir et la porte, canapé et bibliothèque contre les cloisons.
	var hz := PlanNantes.HZ
	var tapis := Construction.boite(n, Vector3(3.0, 0.02, 3.8), Vector3(0, SOL_HALL + 0.01, hz + 5.95), def["tapis"])
	tapis.name = "Tapis"
	Modeles.meuble(n, "bookcaseOpen", Vector3(-4.7, 0, hz + 6.3), 90.0, 2.2)
	Modeles.meuble(n, "loungeSofa", Vector3(4.35, 0, hz + 4.5), -90.0, 2.0)
	Construction.collision_boite(n, Vector3(1.0, 0.8, 2.0), Vector3(4.35, 0.4, hz + 4.5))
	for i in mini(int(def["plantes"]) + 1, PLANTES_HALL.size()):
		Modeles.meuble(n, "pottedPlant", Vector3(PLANTES_HALL[i].x, 0, hz + PLANTES_HALL[i].y), 0.0, 2.2)
	return n
