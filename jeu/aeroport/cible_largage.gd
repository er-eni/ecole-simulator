class_name CibleLargage
extends Node3D
## Une cible de largage : des anneaux peints au sol. Atterrir au parachute près du centre rapporte une prime (voir
## PrecisionParachute, et Chute pour le calcul à l'atterrissage). Les cibles sont dans le groupe « cible_largage ».

const COULEURS: Array[Color] = [Color(0.9, 0.15, 0.12), Color(0.97, 0.97, 0.95), Color(0.15, 0.4, 0.85), Color(0.97, 0.97, 0.95)]


## Pose une cible dont le centre est à `centre` (repère du parent).
static func construire(parent: Node3D, centre: Vector3, avec_panneau: bool = true) -> CibleLargage:
	var c := CibleLargage.new()
	c.name = "CibleLargage"
	c.position = centre
	parent.add_child(c)
	c.add_to_group("cible_largage")
	var anneaux := Equilibrage.PRECISION_ANNEAUX
	for i in range(anneaux.size() - 1, -1, -1):   # du plus grand au plus petit, chacun un peu plus haut
		Construction.cylindre(c, anneaux[i], 0.03, Vector3(0, 0.03 + (anneaux.size() - i) * 0.012, 0), COULEURS[i])
	if avec_panneau:
		var pos := Vector3(anneaux[anneaux.size() - 1] + 3.0, 0.0, 0.0)
		Construction.cylindre(c, 0.08, 3.0, pos + Vector3(0, 1.5, 0), Palette.METAL)
		Construction.boite(c, Vector3(0.2, 1.1, 3.4), pos + Vector3(0, 3.1, 0), Color(0.1, 0.25, 0.5))
		var t := Label3D.new()
		t.text = Textes.t("precision.cible")
		t.font = StyleJeu.police_noire
		t.font_size = 64
		t.pixel_size = 0.0085
		t.modulate = Palette.ACCENT
		t.outline_size = 0
		t.position = pos + Vector3(-0.12, 3.1, 0)
		t.rotation.y = -PI * 0.5
		c.add_child(t)
	return c


## Les centres (monde de la scène) de toutes les cibles posées.
static func centres(arbre: SceneTree) -> Array[Vector3]:
	var liste: Array[Vector3] = []
	for n: Node in arbre.get_nodes_in_group("cible_largage"):
		if n is Node3D and (n as Node3D).is_inside_tree():
			liste.append((n as Node3D).global_position)
	return liste
