class_name FusionDecor
extends RefCounted
## Fusionne les volumes fixes d'un décor (boîtes et cylindres de Construction) en un seul maillage par matériau :
## même apparence, beaucoup moins d'appels de rendu (les façades des dix écoles comptent des centaines de pièces).
## À n'appliquer qu'à un décor qui ne bouge plus : les pièces d'origine sont supprimées. Les nœuds qui ont des
## enfants, les textes et les modèles importés (sans matériau imposé) restent tels quels. Un nœud marqué « mobile »
## (ou « tourne ») n'est pas touché, ni ses enfants : il peut bouger ; on le fusionne à part au besoin.


## Maillages indexés des formes construites à la main (toits).
static var _indexes: Dictionary = {}


## Les boîtes et cylindres sont indexés, pas les toits : mélangés, ceux sans index disparaissent de la fusion.
static func _indexe(maillage: Mesh) -> Mesh:
	var forme := maillage as ArrayMesh
	if forme == null or forme.surface_get_array_index_len(0) > 0:
		return maillage
	if not _indexes.has(forme):
		var outil := SurfaceTool.new()
		outil.create_from(forme, 0)
		outil.index()
		_indexes[forme] = outil.commit()
	return _indexes[forme]


static func fusionner(racine: Node3D) -> void:
	var outils: Dictionary = {}   # [matériau, ombre] -> SurfaceTool
	var fusionnes: Array[MeshInstance3D] = []
	var pile: Array[Array] = [[racine, Transform3D.IDENTITY]]
	while not pile.is_empty():
		var element: Array = pile.pop_back()
		var noeud: Node = element[0]
		var repere: Transform3D = element[1]
		for enfant in noeud.get_children():
			if not enfant is Node3D or not (enfant as Node3D).visible or enfant.has_meta("mobile") or enfant.has_meta("tourne"):
				continue
			var place := repere * (enfant as Node3D).transform
			pile.append([enfant, place])
			var piece := enfant as MeshInstance3D
			if piece == null or piece.get_child_count() > 0 or piece.material_override == null or piece.mesh == null:
				continue
			var cle := [piece.material_override, piece.cast_shadow]
			if not outils.has(cle):
				outils[cle] = SurfaceTool.new()
			(outils[cle] as SurfaceTool).append_from(_indexe(piece.mesh), 0, place)
			fusionnes.append(piece)
	for cle: Array in outils:
		var bloc := MeshInstance3D.new()
		bloc.mesh = (outils[cle] as SurfaceTool).commit()
		bloc.material_override = cle[0]
		bloc.cast_shadow = cle[1]
		racine.add_child(bloc)
	for piece in fusionnes:
		piece.get_parent().remove_child(piece)
		piece.free()
