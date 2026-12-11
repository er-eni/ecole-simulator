class_name LookAgent
extends RefCounted
## Transforme le personnage « male-b » en technicien informatique : on retire sa barbe et sa
## moustache, puis on ajoute lunettes, soul patch, couronne de cheveux (calvitie) et badge.

const MODELE := "character-male-b"
const BRUN := Color(0.27, 0.16, 0.09)
const MONTURE := Color(0.08, 0.08, 0.1)

static var _tete: ArrayMesh


static func appliquer(p: Personnage) -> void:
	var tete := p.modele.find_child("head-mesh", true, false) as MeshInstance3D
	var squelette := p.modele.find_child("Skeleton3D", true, false) as Skeleton3D
	if tete == null or squelette == null:
		return
	if _tete == null:
		_tete = _sans_barbe(tete.mesh)
	tete.mesh = _tete
	var os := squelette.find_bone("head")
	var attache := BoneAttachment3D.new()
	squelette.add_child(attache)
	attache.bone_name = "head"
	# Les coordonnées ci-dessous sont celles du modèle ; on les ramène au repère de l'os.
	var repere := Node3D.new()
	repere.position = -squelette.get_bone_global_rest(os).origin
	attache.add_child(repere)

	# Soul patch (bien visible et bien moche) et bouche
	Construction.boite(repere, Vector3(0.036, 0.05, 0.028), Vector3(0.006, 0.363, 0.168), BRUN)
	Construction.boite(repere, Vector3(0.018, 0.022, 0.034), Vector3(-0.008, 0.342, 0.164), BRUN)
	# Lunettes
	for x: float in [-0.072, 0.072]:
		for barre: Array in [[Vector3(0.095, 0.012, 0.012), Vector3(0, 0.034, 0)], [Vector3(0.095, 0.012, 0.012), Vector3(0, -0.034, 0)],
				[Vector3(0.012, 0.08, 0.012), Vector3(-0.047, 0, 0)], [Vector3(0.012, 0.08, 0.012), Vector3(0.047, 0, 0)]]:
			Construction.boite(repere, barre[0], Vector3(x, 0.487, 0.172) + barre[1], MONTURE)
	Construction.boite(repere, Vector3(0.05, 0.012, 0.012), Vector3(0, 0.5, 0.172), MONTURE)
	# Couronne : crâne dégarni, quelques cheveux sur les côtés et derrière
	for x: float in [-0.164, 0.164]:
		Construction.boite(repere, Vector3(0.02, 0.07, 0.17), Vector3(x, 0.545, -0.085), BRUN)
	Construction.boite(repere, Vector3(0.34, 0.12, 0.02), Vector3(0, 0.52, -0.166), BRUN)
	# Les trois cheveux du dessus
	for x: float in [-0.04, 0.0, 0.04]:
		Construction.boite(repere, Vector3(0.006, 0.05, 0.006), Vector3(x, 0.68, 0.02), BRUN)
	# Badge de technicien sur le torse
	Construction.boite(p, Vector3(0.14, 0.18, 0.03), Vector3(0.13, 0.55, 0.24), Color.WHITE)
	Construction.boite(p, Vector3(0.14, 0.05, 0.035), Vector3(0.13, 0.62, 0.24), Palette.ACCENT_2)


## Copie du maillage de la tête sans les morceaux en relief sous les yeux (barbe, moustache).
static func _sans_barbe(source: Mesh) -> ArrayMesh:
	var tableaux := source.surface_get_arrays(0)
	var sommets: PackedVector3Array = tableaux[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = tableaux[Mesh.ARRAY_INDEX]
	# Composantes connexes (sommets confondus par position)
	var parent := {}
	for s in sommets:
		parent[_cle(s)] = _cle(s)
	for t in indices.size() / 3:
		var a := _racine(parent, _cle(sommets[indices[t * 3]]))
		for j in [1, 2]:
			parent[_racine(parent, _cle(sommets[indices[t * 3 + j]]))] = a
	var boites := {}
	for s in sommets:
		var r := _racine(parent, _cle(s))
		boites[r] = (boites[r] as AABB).expand(s) if boites.has(r) else AABB(s, Vector3.ZERO)
	var gardes := PackedInt32Array()
	for t in indices.size() / 3:
		var b: AABB = boites[_racine(parent, _cle(sommets[indices[t * 3]]))]
		if b.end.y < 0.46 and b.size.z > 0.02:
			continue
		for j in 3:
			gardes.append(indices[t * 3 + j])
	tableaux[Mesh.ARRAY_INDEX] = gardes
	var resultat := ArrayMesh.new()
	resultat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	resultat.surface_set_material(0, source.surface_get_material(0))
	return resultat


static func _cle(p: Vector3) -> Vector3i:
	return Vector3i((p * 10000.0).round())


static func _racine(parent: Dictionary, k: Vector3i) -> Vector3i:
	while parent[k] != k:
		parent[k] = parent[parent[k]]
		k = parent[k]
	return k
