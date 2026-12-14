extends "res://tests/cas_de_test.gd"
## Le plan des écoles en U, pour les sept villes.


func _configurer(ville: String) -> int:
	var d := DonneesEcoles.definition(ville)
	PlanNantes.configurer(d["salles"], bool(d["bureau"]))
	return (d["salles"] as Array).size()


func test_ailes_en_alternance() -> void:
	verifier_egal(PlanNantes.salles_aile(2, -1) + PlanNantes.salles_aile(2, 1), 0, "Nantes : pas d'aile")
	verifier_egal(PlanNantes.salles_aile(3, -1), 1, "la 3e salle est à l'ouest")
	verifier_egal(PlanNantes.salles_aile(3, 1), 0)
	verifier_egal(PlanNantes.salles_aile(8, -1), 3)
	verifier_egal(PlanNantes.salles_aile(8, 1), 3)
	verifier_proche(PlanNantes.recul(2), 0.0, 0.001, "sans aile, l'accueil ne recule pas")
	verifier_proche(PlanNantes.recul(8), -28.0)


func test_salles_postes_et_portes() -> void:
	for ville: String in DonneesEcoles.ORDRE:
		var nb := _configurer(ville)
		verifier_egal(PlanNantes.SALLES.size(), nb, ville)
		var poste := 0
		for s in nb:
			for i in PlanNantes.PLACES[s]:
				verifier_egal(PlanNantes.salle_a(PlanNantes.chaise(poste)), s, "%s : chaise du poste %d" % [ville, poste])
				verifier_egal(PlanNantes.salle_a(PlanNantes.bureau(poste)), s, "%s : bureau du poste %d" % [ville, poste])
				poste += 1
			verifier_egal(PlanNantes.salle_a(PlanNantes.devant_porte(s)), -1, "%s : la porte %d donne sur le couloir" % [ville, s])


## Tout le bâtiment reste dans l'enceinte de l'école, où aucune arme n'est sortie.
func test_batiment_dans_l_enceinte() -> void:
	for ville: String in DonneesEcoles.ORDRE:
		var nb := _configurer(ville)
		for r in PlanNantes.emprises(nb, PlanNantes.AVEC_BUREAU):
			verifier(r.end.y < Equilibrage.TIR_Z_ECOLE, "%s : bâtiment avant la limite" % ville)
			verifier(r.position.y > Limites.Z_MIN, "%s : bâtiment devant la haie du fond" % ville)

## La façade est fusionnée par matériau : même volume, bien moins de pièces.
func test_facade_fusionnee() -> void:
	var racine := Node3D.new()
	FacadeEcole.construire(racine, "paris")
	var avant := _pieces(racine)
	FusionDecor.fusionner(racine)
	var apres := _pieces(racine)
	verifier(avant > 300, "la façade de Paris est faite de nombreuses pièces")
	verifier(apres < 30, "après fusion : un maillage par matériau (%d)" % apres)
	racine.free()


func _pieces(racine: Node) -> int:
	var total := 1 if racine is MeshInstance3D else 0
	for enfant in racine.get_children():
		total += _pieces(enfant)
	return total
