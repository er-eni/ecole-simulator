class_name DecorSalles
extends RefCounted
## Décoration intérieure (visuelle, sans règle) : bibliothèques, affiches et plantes dans les salles, tapis, bancs
## et plantes dans le hall. Les couleurs viennent du thème choisi (DonneesDecor). Rien ne gêne les allées.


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
		Modeles.meuble(repere, "bookcaseOpen", Vector3(-cote * 5.62, 0, 0.2), -cote * 90.0, 2.2)
		# Affiches sur le mur du côté de la porte et sur celui d'en face.
		for i in 3:
			var couleur: Color = affiches[(i + s) % affiches.size()]
			Construction.boite(repere, Vector3(0.04, 0.8, 0.6), Vector3(cote * 5.9, 1.9, -1.9 + i * 1.3), couleur)
			Construction.boite(repere, Vector3(0.05, 0.86, 0.66), Vector3(cote * 5.92, 1.9, -1.9 + i * 1.3), Color(0.15, 0.15, 0.18))
		# Plantes au fond (en plus de celles du confort) selon le thème.
		for k in int(def["plantes"]):
			Modeles.meuble(repere, "plantSmall2", Vector3(-cote * 5.4, 0, -2.9 + k * 0.9), 0.0, 2.0)
	# Hall : tapis sous les pas, banc et bibliothèque contre les murs.
	var hz := PlanNantes.HZ
	var tapis := Construction.boite(n, Vector3(3.0, 0.02, 5.0), Vector3(0, 0.012, hz + 6.5), def["tapis"])
	tapis.name = "Tapis"
	Modeles.meuble(n, "bookcaseOpen", Vector3(-5.2, 0, hz + 8.4), 90.0, 2.2)
	Modeles.meuble(n, "loungeSofa", Vector3(5.4, 0, hz + 8.0), -90.0, 2.0)
	Construction.collision_boite(n, Vector3(1.0, 0.8, 2.0), Vector3(5.4, 0.4, hz + 8.0))
	for i in int(def["plantes"]) + 1:
		Modeles.meuble(n, "pottedPlant", Vector3(-5.2 + i * 0.8, 0, hz + 5.3), 0.0, 2.2)
	return n
