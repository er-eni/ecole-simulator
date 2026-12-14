extends "res://tests/cas_de_test.gd"
## Correctifs v0.30 : décors des écoles visibles, pauses à la bonne place dans toutes les villes, personnel après un reset.


func test_personnel_disponible_apres_un_reset() -> void:
	var s := {"renaissances": 1.0, "eleves_diplomes": 40.0, "vie_eleves_diplomes": 40.0}
	verifier(Deblocages.personnel(s) and Deblocages.ameliorations(s), "onglets ouverts")
	verifier(Deblocages.agent(s) and Deblocages.profs(s), "tout le personnel est proposé")
	verifier(not Deblocages.personnel({}), "un nouveau joueur découvre toujours petit à petit")


func test_pauses_dans_l_accueil_de_chaque_ville() -> void:
	for ville: String in DonneesEcoles.ORDRE:
		var def := DonneesEcoles.definition(ville)
		PlanNantes.configurer(def["salles"], bool(def["bureau"]))
		var racine := Node3D.new()
		var pauses := DecorPauses.construire(racine)
		for type: String in pauses:
			var p: Vector3 = (pauses[type]["racine"] as Node3D).position
			verifier(p.z > PlanNantes.HZ and p.z < PlanNantes.Z_FACADE and p.x > 5.0 and p.x < PlanNantes.X_AILE,
				"%s : %s dans la salle de pause" % [ville, type])
		racine.free()
	_plan_de_depart()


func test_decor_visible_et_dans_les_murs() -> void:
	for ville: String in DonneesEcoles.ORDRE:
		var def := DonneesEcoles.definition(ville)
		PlanNantes.configurer(def["salles"], bool(def["bureau"]))
		var racine := Node3D.new()
		var decor := DecorSalles.construire(racine, "retro")
		var tapis := decor.get_node("Tapis") as MeshInstance3D
		var boite := tapis.mesh.get_aabb()
		verifier(tapis.position.y + boite.end.y > DecorSalles.SOL_HALL, "%s : le tapis dépasse du sol" % ville)
		verifier(tapis.position.z + boite.end.z < PlanNantes.Z_FACADE, "%s : le tapis reste à l'intérieur" % ville)
		racine.free()
	_plan_de_depart()


## Le plan des écoles est global : on remet celui de la première ville pour les tests suivants.
func _plan_de_depart() -> void:
	var def := DonneesEcoles.definition("nantes")
	PlanNantes.configurer(def["salles"], bool(def["bureau"]))
