class_name DistanceDecor
extends RefCounted
## Les petits décors (lampadaires, panneaux, bancs, poubelles…) ne sont plus dessinés au-delà d'une certaine distance :
## on ne les distingue plus, et chacun coûte un appel de rendu. Ne touche ni aux collisions ni au comportement.


## Limite la portée d'affichage des petites pièces sous `racine`. Renvoie le nombre de pièces limitées.
static func limiter(racine: Node, portee: float = Equilibrage.DECOR_PORTEE_M, taille_max: float = Equilibrage.DECOR_PETIT_M) -> int:
	var nombre := 0
	for n: Node in racine.find_children("*", "MeshInstance3D", true, false):
		var piece := n as MeshInstance3D
		if piece.mesh == null or piece.visibility_range_end > 0.0:
			continue
		if _est_petit(piece, taille_max):
			piece.visibility_range_end = portee
			piece.visibility_range_end_margin = 8.0
			nombre += 1
	return nombre


## Vrai si la pièce, à son échelle réelle, tient dans une boîte de `taille_max` mètres de côté.
static func _est_petit(piece: MeshInstance3D, taille_max: float) -> bool:
	var boite := piece.mesh.get_aabb().size
	var echelle := piece.global_transform.basis.get_scale() if piece.is_inside_tree() else piece.transform.basis.get_scale()
	return maxf(boite.x * absf(echelle.x), maxf(boite.y * absf(echelle.y), boite.z * absf(echelle.z))) <= taille_max
