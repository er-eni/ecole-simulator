class_name Personnage
extends Node3D
## PNJ animé (Kenney Mini Characters, CC0) : suit des points de passage, s'assoit,
## affiche une bulle (« ? », « ! ») et une barre de progression au-dessus de la tête.
## Pas de navmesh : l'école fournit les chemins (points de passage simples).

signal arrive

const HAUTEUR := 1.62
const ANIMATIONS_EN_BOUCLE: Array[String] = ["idle", "walk", "sprint", "sit", "holding-both"]
const MATERIAU_BARRE := preload("res://jeu/personnages/barre.gdshader")

var modele: Node3D
var animations: AnimationPlayer
var vitesse: float = Equilibrage.PNJ_VITESSE_MARCHE
## Animation jouée à l'arrêt (« idle », « sit »…).
var animation_repos: String = "idle"
## Point vers lequel se tourner à l'arrivée (Vector3), ou null.
var point_de_regard: Variant = null

## Niveau de détail actuel : 0 plein, 1 sans ombre, 2 sans animation, 3 masqué (voir PNJ_LOD_*).
var _niveau: int = 0
var _prochain_lod: float = 0.0
var _meshes: Array[GeometryInstance3D] = []
var _en_vue: bool = true
var _anim_acc: float = 0.0
var _progression_affichee: float = -1.0
var _chemin: Array[Vector3] = []
var _bulle: Label3D
var _barre: MeshInstance3D
var _tween_bulle: Tween
var _animation_ponctuelle: float = 0.0

static var _materiau_barre: ShaderMaterial


## Crée un personnage (nom de modèle Kenney, ou aléatoire si vide).
## « repere » : le nœud dans le repère duquel est donnée la position (le quartier, qui peut être déplacé et tourné) ;
## sans lui, position_depart est une position de la scène.
static func creer(parent: Node3D, position_depart: Vector3, nom_modele: String = "", repere: Node3D = null) -> Personnage:
	var p := Personnage.new()
	var nom: String = nom_modele if nom_modele != "" else Modeles.PERSONNAGES.pick_random()
	p.modele = Modeles.scene(Modeles.DOSSIER_PERSONNAGES + nom + ".glb").instantiate() as Node3D
	p.modele.scale = Vector3.ONE * Modeles.ECHELLE_PERSONNAGE
	p.add_child(p.modele)
	parent.add_child(p)
	p.global_position = repere.to_global(position_depart) if repere != null else position_depart
	return p


func _ready() -> void:
	animations = modele.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for n: Node in modele.find_children("*", "GeometryInstance3D", true, false):
		_meshes.append(n as GeometryInstance3D)
	_prochain_lod = randf() * Equilibrage.PNJ_LOD_INTERVALLE_S   # les personnages ne se recalculent pas tous au même moment
	if animations != null:
		# L'animation est avancée à la main (voir _avancer_animation) : moins souvent quand on est loin ou hors de vue.
		animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		# Les animations importées ne bouclent pas : on règle celles qui doivent tourner en continu.
		for nom in ANIMATIONS_EN_BOUCLE:
			if animations.has_animation(nom):
				animations.get_animation(nom).loop_mode = Animation.LOOP_LINEAR
		animations.animation_finished.connect(func(_n: StringName) -> void: _animation_ponctuelle = 0.0)
	jouer(animation_repos)


func _process(delta: float) -> void:
	_avancer_animation(delta)
	_prochain_lod -= delta
	if _prochain_lod <= 0.0:
		_prochain_lod = Equilibrage.PNJ_LOD_INTERVALLE_S
		_regler_detail()
	if _animation_ponctuelle > 0.0:
		_animation_ponctuelle -= delta
	if _chemin.is_empty():
		if _animation_ponctuelle <= 0.0:
			jouer(animation_repos)
		return
	var cible := _chemin[0]
	var vers := cible - global_position
	vers.y = 0.0
	var distance := vers.length()
	var pas := vitesse * delta
	if distance <= pas:
		global_position = Vector3(cible.x, global_position.y, cible.z)
		_chemin.pop_front()
		if _chemin.is_empty():
			if point_de_regard is Vector3:
				orienter_vers(point_de_regard)
			arrive.emit()
		return
	var direction := vers / distance
	global_position += direction * pas
	# Rotation douce vers la direction de marche (le modèle regarde vers +Z).
	var angle := atan2(direction.x, direction.z)
	rotation.y = lerp_angle(rotation.y, angle, 1.0 - exp(-12.0 * delta))
	jouer("sprint" if vitesse > Equilibrage.PNJ_VITESSE_MARCHE * 1.4 else "walk")


## Avance l'animation : jamais hors du champ de la caméra ou trop loin, par petits pas régulièrement sinon.
func _avancer_animation(delta: float) -> void:
	if animations == null or animations.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:
		return
	if _niveau >= 2 or not _en_vue:
		_anim_acc = 0.0
		return
	_anim_acc += delta
	var pas := Equilibrage.PNJ_ANIM_PAS_PROCHE_S if _niveau == 0 else Equilibrage.PNJ_ANIM_PAS_MOYEN_S
	if _anim_acc >= pas:
		animations.advance(_anim_acc)
		_anim_acc = 0.0


## Pour un corps à terre : l'animation de chute doit se jouer toute seule, sans passer par la boucle du personnage.
func animation_automatique() -> void:
	if animations != null:
		animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE


## Moins de détail quand le personnage est loin de la caméra : c'est lui qui coûte le plus (modèle animé + ombre),
## et beaucoup d'élèves et de PNJ font ramer le navigateur.
func _regler_detail() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var niveau := 0
	if camera != null:
		_en_vue = camera.is_position_in_frustum(global_position + Vector3(0.0, HAUTEUR * 0.5, 0.0)) \
			or camera.global_position.distance_to(global_position) < 2.5
		var d := camera.global_position.distance_to(global_position) / Qualite.facteur_lod
		if d > Equilibrage.PNJ_LOD_MASQUE_M:
			niveau = 3
		elif d > Equilibrage.PNJ_LOD_ANIMATION_M:
			niveau = 2
		elif d > Equilibrage.PNJ_LOD_OMBRE_M:
			niveau = 1
	if niveau == _niveau:
		return
	_niveau = niveau
	modele.visible = niveau < 3
	var ombre := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if niveau == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m in _meshes:
		m.cast_shadow = ombre


## Préchauffage de l'affichage : montrer le modèle même très loin ; le niveau de détail sera recalculé ensuite.
func tout_montrer() -> void:
	modele.visible = true
	_niveau = -1


## Suit une liste de points (au sol). Le signal « arrive » est émis au dernier point.
func aller(points: Array[Vector3], p_vitesse: float = Equilibrage.PNJ_VITESSE_MARCHE) -> void:
	_chemin = points.duplicate()
	vitesse = p_vitesse
	if _chemin.is_empty():
		arrive.emit()


func en_marche() -> bool:
	return not _chemin.is_empty()


func arreter() -> void:
	_chemin.clear()


func orienter_vers(point: Vector3) -> void:
	var v := point - global_position
	if Vector2(v.x, v.z).length() > 0.01:
		rotation.y = atan2(v.x, v.z)


func jouer(nom: String) -> void:
	if animations == null or not animations.has_animation(nom):
		return
	if animations.current_animation != nom:
		animations.play(nom, 0.2)


## Animation ponctuelle (« emote-yes », « interact-right »…) puis retour au repos.
func geste(nom: String) -> void:
	if animations == null or not animations.has_animation(nom):
		return
	animations.play(nom, 0.1)
	_animation_ponctuelle = animations.get_animation(nom).length


# --- Bulle au-dessus de la tête ---

func afficher_bulle(texte: String, couleur: Color) -> void:
	if _bulle == null:
		_bulle = Label3D.new()
		_bulle.font = StyleJeu.police_noire
		_bulle.font_size = 96
		_bulle.outline_size = 28
		_bulle.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
		_bulle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bulle.pixel_size = 0.004
		_bulle.position = Vector3(0.0, HAUTEUR + 0.35, 0.0)
		add_child(_bulle)
		_tween_bulle = _bulle.create_tween().set_loops()
		_tween_bulle.tween_property(_bulle, "position:y", HAUTEUR + 0.5, 0.5).set_trans(Tween.TRANS_SINE)
		_tween_bulle.tween_property(_bulle, "position:y", HAUTEUR + 0.35, 0.5).set_trans(Tween.TRANS_SINE)
	_bulle.text = texte
	_bulle.modulate = couleur
	_bulle.visible = true


func masquer_bulle() -> void:
	if _bulle != null:
		_bulle.visible = false


# --- Barre de progression ---

func afficher_barre(visible_barre: bool, hauteur: float = HAUTEUR + 0.25) -> void:
	if _barre == null:
		if _materiau_barre == null:
			_materiau_barre = ShaderMaterial.new()
			_materiau_barre.shader = MATERIAU_BARRE
		_barre = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.75, 0.11)
		_barre.mesh = q
		_barre.material_override = _materiau_barre
		_barre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_barre)
	_barre.position = Vector3(0.0, hauteur, 0.0)
	_barre.visible = visible_barre


func definir_progression(valeur: float) -> void:
	if _barre != null and not is_equal_approx(valeur, _progression_affichee):
		_progression_affichee = valeur
		_barre.set_instance_shader_parameter("progression", clampf(valeur, 0.0, 1.0))


## Toque de diplômé posée sur la tête.
func mettre_toque() -> void:
	var toque := Node3D.new()
	toque.position = Vector3(0.0, HAUTEUR - 0.02, 0.0)
	add_child(toque)
	Construction.boite(toque, Vector3(0.5, 0.04, 0.5), Vector3(0.0, 0.1, 0.0), Palette.FOND_SOMBRE)
	Construction.cylindre(toque, 0.17, 0.12, Vector3(0.0, 0.04, 0.0), Palette.FOND_SOMBRE)
	Construction.boite(toque, Vector3(0.03, 0.18, 0.03), Vector3(0.22, 0.03, 0.0), Palette.ACCENT, 0.8)
	Effets.apparition(toque)
