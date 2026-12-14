extends "res://tests/cas_de_test.gd"
## Fenêtres transparentes : les murs sont vraiment percés derrière les vitres.


func test_mur_perce() -> void:
	var racine := Node3D.new()
	var trous: Array[Rect2] = [Rect2(1.0, 1.0, 2.0, 1.0), Rect2(-3.0, 1.0, 1.0, 1.0)]
	Construction.mur_perce(racine, -5.0, 5.0, 0.0, 3.0, 0.2, trous, Color.WHITE)
	var surface := 0.0
	for piece: Node in racine.get_children():
		var boite := (piece as MeshInstance3D).mesh as BoxMesh
		surface += boite.size.x * boite.size.y
		for t: Rect2 in trous:
			var c := t.get_center()
			verifier(not _contient(piece as MeshInstance3D, Vector3(c.x, c.y, 0)), "ouverture libre")
	verifier_proche(surface, 30.0 - 3.0, 0.001, "tout le reste du mur est là")
	racine.free()


func test_maison_fenetres_ouvertes() -> void:
	var parent := _hote()
	var racine: Node3D = InterieurMaison.construire(parent, "petite")["racine"]
	var plan: Array = InterieurMaison.PLANS["petite"]
	# On traverse la fenêtre du fond (à côté du meneau) : seule la vitre est sur le trajet.
	var point := Vector3(float(plan[0]) * 0.28 + 0.4, 1.7, float(plan[1]) * 0.5)
	var opaques := 0
	var vitres := 0
	for piece: Node in racine.find_children("*", "MeshInstance3D", true, false):
		var mi := piece as MeshInstance3D
		if _traverse(mi, point - Vector3(0, 0, 0.3), point + Vector3(0, 0, 0.3)):
			if mi.material_override == Construction.materiau_verre():
				vitres += 1
			else:
				opaques += 1
	verifier_egal(opaques, 0, "rien d'opaque dans la fenêtre")
	verifier(vitres > 0, "une vitre la ferme")
	parent.free()

func test_verres_partages() -> void:
	verifier(Construction.materiau_verre() == Construction.materiau_verre(), "un seul matériau")
	verifier(Construction.materiau_verre() != Construction.materiau_verre(true), "vitre sur mur plein à part")


## Le point (repère du mur) est-il dans la boîte englobante de la pièce ?
func _contient(piece: MeshInstance3D, point: Vector3) -> bool:
	return (piece.transform * piece.mesh.get_aabb()).has_point(point)


## Le segment (repère du monde) rencontre-t-il un des triangles de la pièce ?
func _traverse(piece: MeshInstance3D, depart: Vector3, arrivee: Vector3) -> bool:
	var inverse := piece.global_transform.affine_inverse()
	var faces := piece.mesh.get_faces()
	for i in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(inverse * depart, inverse * arrivee, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false


## Un nœud provisoire dans la scène des tests (les personnages et les positions monde l'exigent).
func _hote() -> Node3D:
	var n := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(n)
	return n
