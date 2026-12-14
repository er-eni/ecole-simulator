class_name HelicoPaparazzi
extends Node3D
## Un hélicoptère de paparazzi tourne autour de moi et me mitraille de flashs, avec des gros titres absurdes.
## On peut l'abattre (quelques tirs) : la caméra est revendue pour une prime. Sinon, il repart au bout d'un moment.

signal termine(abattu: bool)

var joueur: Joueur

var _helico: Node3D
var _entree: Dictionary
var _angle: float = 0.0
var _temps: float = 0.0
var _flash: float = 3.0
var _couche: CanvasLayer
var _voile: ColorRect
var _abattu: bool = false
var _parti: bool = false


static func creer(parent: Node3D, p_joueur: Joueur) -> HelicoPaparazzi:
	var h := HelicoPaparazzi.new()
	h.joueur = p_joueur
	parent.add_child(h)
	h._construire()
	return h


func _construire() -> void:
	_helico = Node3D.new()
	add_child(_helico)
	var visuel := Node3D.new()
	_helico.add_child(visuel)
	ModelesAeronefs.construire(visuel, "helico")
	# Un grand « PRESSE » sur le flanc.
	var etiquette := Label3D.new()
	etiquette.text = Textes.t("papa.presse")
	etiquette.font = StyleJeu.police_noire
	etiquette.font_size = 80
	etiquette.pixel_size = 0.006
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.outline_size = 14
	etiquette.outline_modulate = Color(0.08, 0.06, 0.12)
	etiquette.position = Vector3(0, 3.2, 0)
	_helico.add_child(etiquette)
	_angle = randf() * TAU
	_helico.global_position = joueur.global_position + Vector3(sin(_angle), 0, cos(_angle)) * 120.0 + Vector3(0, 45.0, 0)
	_entree = ActeursTirables.enregistrer(_helico, 2.6, 1.2, Equilibrage.PAPARAZZI_VIE, _sur_abattu)
	_couche = CanvasLayer.new()
	_couche.layer = 44
	add_child(_couche)
	_voile = ColorRect.new()
	_voile.color = Color(1, 1, 1, 0)
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_couche.add_child(_voile)


func _process(delta: float) -> void:
	_temps += delta
	_tourner_rotors(delta)
	if _abattu:
		return
	if not _parti and _temps >= Equilibrage.PAPARAZZI_DUREE_S:
		_parti = true
		termine.emit(false)
		Compte.envoyer_contrat_fin("paparazzi")
		ActeursTirables.retirer(_entree)
		get_tree().create_timer(8.0).timeout.connect(queue_free)
	var centre := joueur.global_position
	if _parti:
		_helico.global_position += Vector3(sin(_angle), 0.5, cos(_angle)) * 22.0 * delta
		return
	_angle += 0.45 * delta
	var cible := centre + Vector3(sin(_angle), 0, cos(_angle)) * 15.0 + Vector3(0, 17.0, 0)
	var vers := cible - _helico.global_position
	_helico.global_position += vers.normalized() * minf(vers.length(), 26.0 * delta)
	_helico.rotation.y = lerp_angle(_helico.rotation.y, OutilsEvenements.cap_vers(_helico.global_position, centre) + PI, 1.0 - exp(-3.0 * delta))
	_helico.rotation.z = lerpf(_helico.rotation.z, 0.2, 0.05)
	_flash -= delta
	if _flash <= 0.0:
		_flash = randf_range(3.5, 6.5)
		_eclair()


func _tourner_rotors(delta: float) -> void:
	for n: Node in _helico.find_children("*", "Node3D", true, false):
		if n.has_meta("tourne"):
			(n as Node3D).rotate(n.get_meta("tourne") as Vector3, 28.0 * delta)


func _eclair() -> void:
	_voile.color.a = 0.55
	create_tween().tween_property(_voile, "color:a", 0.0, 0.35)
	Bandeau.afficher(self, Textes.t("papa.flash"), Textes.t("papa.titre_%d" % (randi() % 8)), Palette.ACCENT_2, 3.2)


func _sur_abattu() -> void:
	_abattu = true
	termine.emit(true)
	Compte.envoyer_contrat_fin("paparazzi")
	EtatJeu.portefeuille.ajouter(Equilibrage.PAPARAZZI_PRIME)
	Effets.nombre_flottant(self, _helico.global_position, "+%d €" % int(Equilibrage.PAPARAZZI_PRIME), Palette.ARGENT, 90)
	OutilsEvenements.feu(_helico, Vector3(0, 0.5, 0), 1.6)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_helico, "global_position:y", 0.3, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_helico, "rotation:y", _helico.rotation.y + 8.0, 1.8)
	tw.tween_property(_helico, "rotation:z", 0.6, 1.8)
	get_tree().create_timer(9.0).timeout.connect(queue_free)


func _exit_tree() -> void:
	if not _entree.is_empty():
		ActeursTirables.retirer(_entree)
