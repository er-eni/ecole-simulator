class_name MaisonsVille
extends Node3D
## Les dix parcelles de maison du centre (en ligne) : chacune montre un terrain à vendre, le chantier d'un joueur ou sa
## maison terminée, selon ce que dit le serveur (Compte.maisons). Les parcelles sont posées le long des quatre bras des
## routes ; les maisons elles-mêmes sont dans ModelesMaisons et les chantiers dans ChantierMaison.

## Intervalle entre deux mises à jour des panneaux et de l'avancement (la liste du serveur, elle, arrive en direct).
const RAFRAICHIR_S := 1.0

var quartier: Quartier

var _parcelles: Array[Node3D] = []
var _contenu: Array[Node3D] = []
var _signature: Array[String] = []
var _panneaux: Array[Label3D] = []
var _depuis: float = 0.0


static func construire(q: Quartier) -> MaisonsVille:
	var m := MaisonsVille.new()
	m.name = "Maisons"
	m.quartier = q
	q.add_child(m)
	return m


func _ready() -> void:
	for p in DonneesMaisons.nombre():
		_poser_parcelle(p)
		_contenu.append(null)
		_signature.append("")
	Compte.maisons_changees.connect(_rafraichir)
	_rafraichir()


func _process(delta: float) -> void:
	_depuis += delta
	if _depuis >= RAFRAICHIR_S:
		_depuis = 0.0
		_rafraichir()


## Une parcelle : pelouse, trottoir, panneau sur son piquet. Les maisons s'y ajoutent ensuite.
func _poser_parcelle(p: int) -> void:
	var e := DonneesMaisons.emplacement(p)
	var n := Node3D.new()
	n.name = "Parcelle%d" % p
	n.position = e["pos"]
	n.rotation.y = e["lacet"]
	add_child(n)
	_parcelles.append(n)
	var l := DonneesMaisons.LARGEUR
	var pr := DonneesMaisons.PROFONDEUR
	Construction.boite(n, Vector3(l, 0.04, pr), Vector3(0, 0.02, pr * 0.5), Color(0.5, 0.76, 0.4))
	Construction.boite(n, Vector3(l, 0.05, 0.3), Vector3(0, 0.025, 0.15), Color(0.7, 0.69, 0.66))
	# Panneau : un piquet à l'angle de la parcelle, côté route, face à la route
	var coin := Vector3(-l * 0.5 + 1.2, 0.0, 1.2)
	Construction.cylindre(n, 0.05, 1.9, coin + Vector3(0, 0.95, 0), Palette.METAL)
	Construction.boite(n, Vector3(2.4, 1.3, 0.08), coin + Vector3(0, 1.9, 0), Color(0.95, 0.95, 0.92))
	var titre := quartier.texte_3d(n, "", coin + Vector3(0, 2.2, -0.06), 60, Color(0.75, 0.1, 0.1), PI)
	titre.outline_size = 0
	var ligne := quartier.texte_3d(n, "", coin + Vector3(0, 1.75, -0.06), 40, Color(0.15, 0.15, 0.2), PI)
	ligne.outline_size = 0
	var numero := quartier.texte_3d(n, "", coin + Vector3(0, 1.4, -0.06), 34, Color(0.35, 0.35, 0.4), PI)
	numero.outline_size = 0
	titre.name = "Titre"
	ligne.name = "Ligne"
	numero.name = "Numero"
	_panneaux.append(titre)


## Met à jour chaque parcelle d'après la liste du serveur et l'heure (avancement des chantiers).
func _rafraichir() -> void:
	var heure := Compte.heure_serveur_s()
	for p in DonneesMaisons.nombre():
		var entree := ReglesMaisons.entree_parcelle(Compte.maisons, p)
		var n := _parcelles[p]
		var titre: Label3D = n.get_node("Titre")
		var ligne: Label3D = n.get_node("Ligne")
		var numero: Label3D = n.get_node("Numero")
		numero.text = Textes.t("maison.panneau_numero", {"numero": p + 1})
		var sig := ""
		if entree.is_empty():
			titre.text = Textes.t("maison.panneau_vente")
			ligne.text = FormatNombres.argent(DonneesMaisons.prix_parcelle())
		else:
			var etat := ReglesMaisons.etat_visuel(entree, heure)
			if str(etat["chantier"]) != "":
				var id := str(etat["chantier"])
				sig = "chantier:%s:%d" % [id, ChantierMaison.palier(float(etat["progression"]))]
				titre.text = Textes.t("maison.panneau_chantier", {"nom": Textes.t("maison." + id)})
				ligne.text = FormatNombres.duree(float(etat["reste_s"]))
			else:
				var id := str(etat["maison"])
				sig = "maison:%s" % id
				titre.text = Textes.t("maison." + id) if id != "" else Textes.t("maison.panneau_proprio", {"nom": str(entree["nom"])})
				ligne.text = Textes.t("maison.panneau_proprio", {"nom": str(entree["nom"])}) if id != "" else ""
		if sig != _signature[p]:
			_changer(p, sig, entree)
	titre_couleurs()


func titre_couleurs() -> void:
	for p in DonneesMaisons.nombre():
		var libre := _signature[p] == ""
		(_panneaux[p] as Label3D).modulate = Color(0.75, 0.1, 0.1) if libre else Color(0.1, 0.35, 0.65)


## La parcelle change d'aspect : on remplace son contenu (et on prévient le joueur si c'est sa maison qui vient d'être finie).
func _changer(p: int, sig: String, entree: Dictionary) -> void:
	var avant := _signature[p]
	_signature[p] = sig
	if _contenu[p] != null:
		_contenu[p].queue_free()
		_contenu[p] = null
	if sig.begins_with("chantier:"):
		var morceaux := sig.split(":")
		var etat := ReglesMaisons.etat_visuel(entree, Compte.heure_serveur_s())
		_contenu[p] = ChantierMaison.construire(_parcelles[p], morceaux[1], float(etat["progression"]))
	elif sig.begins_with("maison:") and sig != "maison:":
		_contenu[p] = ModelesMaisons.construire(_parcelles[p], sig.substr(7))
		if str(entree.get("nom", "")) == Compte.nom:
			EntreeMaison.poser_porte(_contenu[p], sig.substr(7))
	if avant.begins_with("chantier:") and sig.begins_with("maison:") and str(entree.get("nom", "")) == Compte.nom \
			and quartier != null and quartier.ecole != null:
		GrosseAlerte.afficher(quartier.ecole, Textes.t("maison.terminee", {"nom": Textes.t("maison." + sig.substr(7))}), 4.0)
