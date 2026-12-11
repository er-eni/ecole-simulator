class_name FenetreConstructeur
extends MiniJeu
## Le constructeur de maisons : à gauche le plan des dix parcelles (on clique sur une parcelle libre pour l'acheter), à
## droite les dix maisons à construire. Une parcelle par joueur ; changer de maison démolit l'ancienne. Le serveur
## décide (Compte.acheter_parcelle / construire_maison) : le jeu ne débite que quand il confirme.

const COULEUR_LIBRE := Color(0.45, 0.8, 0.4)
const COULEUR_PRISE := Color(0.55, 0.55, 0.6)
const COULEUR_MIENNE := Color(1.0, 0.714, 0.153)
const COULEUR_CHOIX := Color(0.2, 0.75, 0.95)

var _carte: CartePlan
var _lignes: Dictionary = {}   # id -> Button
var _caisse: Label
var _etat: Label
var _message: Label
var _description: Label
var _acheter: Button
var _apercu: ApercuMaison
var _catalogue_nom: Label
var _catalogue_infos: Label
var _dialogue: Control = null
var _choix: int = -1
var _attente_s: float = 0.0
var _depuis: float = 0.0


func construire() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree_exiting.connect(func() -> void: Input.mouse_mode = Parametres.mode_souris_jeu())
	panneau.custom_minimum_size = Vector2(1620, 0)
	contenu.add_theme_constant_override("separation", 10)
	titre(Textes.t("maison.titre"))
	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 30)
	contenu.add_child(entete)
	_caisse = StyleJeu.label("", 22, Palette.ARGENT, true)
	entete.add_child(_caisse)
	_etat = StyleJeu.label("", 22, Palette.TEXTE)
	_etat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_etat.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	entete.add_child(_etat)
	var colonnes := HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 22)
	contenu.add_child(colonnes)
	# Gauche : le plan des parcelles et le bouton d'achat
	var gauche := VBoxContainer.new()
	gauche.add_theme_constant_override("separation", 8)
	colonnes.add_child(gauche)
	gauche.add_child(StyleJeu.label(Textes.t("maison.parcelle_titre", {"prix": FormatNombres.argent(DonneesMaisons.prix_parcelle())}), 20, Palette.ACCENT_2, true))
	_carte = CartePlan.new()
	_carte.custom_minimum_size = Vector2(340, 340)
	_carte.choisie.connect(_choisir_parcelle)
	gauche.add_child(_carte)
	_acheter = Button.new()
	_acheter.custom_minimum_size = Vector2(0, 52)
	_acheter.add_theme_font_size_override("font_size", 22)
	_acheter.focus_mode = Control.FOCUS_NONE
	_acheter.pressed.connect(_acheter_parcelle)
	gauche.add_child(_acheter)
	# Milieu : les dix maisons
	var milieu := VBoxContainer.new()
	milieu.add_theme_constant_override("separation", 5)
	milieu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonnes.add_child(milieu)
	milieu.add_child(StyleJeu.label(Textes.t("maison.modeles_titre"), 20, Palette.ACCENT_2, true))
	for id in DonneesMaisons.IDS:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 18)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_construire.bind(id))
		b.mouse_entered.connect(_decrire.bind(id))
		milieu.add_child(b)
		_lignes[id] = b
	var aide := StyleJeu.label(Textes.t("maison.aide"), 18, Palette.TEXTE_DOUX)
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	milieu.add_child(aide)
	# Droite : le catalogue (la photo de la maison survolée)
	var droite := VBoxContainer.new()
	droite.add_theme_constant_override("separation", 6)
	colonnes.add_child(droite)
	droite.add_child(StyleJeu.label(Textes.t("maison.catalogue"), 20, Palette.ACCENT_2, true))
	_apercu = ApercuMaison.new()
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", StyleJeu.boite(Color(0.08, 0.09, 0.15, 1.0), 10, 6, Palette.ACCENT))
	cadre.add_child(_apercu)
	droite.add_child(cadre)
	_catalogue_nom = StyleJeu.label("", 26, Palette.ACCENT, true)
	droite.add_child(_catalogue_nom)
	_catalogue_infos = StyleJeu.label("", 20, Palette.ARGENT)
	droite.add_child(_catalogue_infos)
	_description = StyleJeu.label(Textes.t("maison.catalogue_survol"), 18, Palette.TEXTE_DOUX)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.custom_minimum_size = Vector2(ApercuMaison.TAILLE.x, 0)
	droite.add_child(_description)
	_message = ligne(" ", 24, Palette.ACCENT_2)
	Compte.maisons_changees.connect(_actualiser)
	Compte.maison_message.connect(_sur_reponse)
	# Le catalogue s'ouvre sur ma maison, sinon sur la première.
	var actuelle := str(ReglesMaisons.etat_visuel(_entree(), Compte.heure_serveur_s())["maison"]) if not _entree().is_empty() else ""
	_decrire(actuelle if actuelle != "" else DonneesMaisons.IDS[0])
	_actualiser()


func _process(delta: float) -> void:
	_depuis += delta
	if _attente_s > 0.0:
		_attente_s = maxf(_attente_s - delta, 0.0)
	if _depuis >= 0.5:
		_depuis = 0.0
		_actualiser()


func _entree() -> Dictionary:
	return ReglesMaisons.entree_de(Compte.maisons, Compte.nom)


func _choisir_parcelle(p: int) -> void:
	if _entree().is_empty() and ReglesMaisons.entree_parcelle(Compte.maisons, p).is_empty():
		_choix = p
		_actualiser()


func _acheter_parcelle() -> void:
	var refus := ReglesMaisons.refus_parcelle(EtatJeu.portefeuille.argent, Compte.maisons, Compte.nom, _choix)
	if _attente_s > 0.0:
		return
	if refus != "":
		_dire(Textes.t("maison.refus." + refus), true)
		return
	_attente_s = 3.0
	Compte.acheter_parcelle(_choix)


func _construire(id: String) -> void:
	if _attente_s > 0.0:
		return
	var heure := Compte.heure_serveur_s()
	var refus := ReglesMaisons.refus_construction(EtatJeu.portefeuille.argent, Compte.maisons, Compte.nom, id, heure)
	if refus != "":
		_dire(Textes.t("maison.refus." + refus), true)
		return
	var etat := ReglesMaisons.etat_visuel(_entree(), heure)
	if str(etat["maison"]) != "":
		# Remplacer une maison la démolit : une fenêtre demande d'abord confirmation.
		_demander_confirmation(str(etat["maison"]), id)
		return
	_lancer_construction(id)


func _lancer_construction(id: String) -> void:
	_attente_s = 3.0
	Compte.construire_maison(id)


## Fenêtre « Es-tu sûr ? » : changer de maison détruit l'ancienne sans remboursement.
func _demander_confirmation(ancienne: String, nouvelle: String) -> void:
	if _dialogue != null:
		return
	_dialogue = Control.new()
	_dialogue.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialogue.theme = StyleJeu.theme
	add_child(_dialogue)
	var fond := ColorRect.new()
	fond.color = Color(0.03, 0.02, 0.07, 0.8)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialogue.add_child(fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue.add_child(centre)
	var boite := PanelContainer.new()
	boite.custom_minimum_size = Vector2(820, 0)
	boite.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.PANNEAU, 24, 28, Palette.DANGER))
	centre.add_child(boite)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 18)
	boite.add_child(colonne)
	var titre_dialogue := StyleJeu.label(Textes.t("maison.confirmer_titre"), 44, Palette.DANGER, true)
	titre_dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(titre_dialogue)
	var texte := StyleJeu.label(Textes.t("maison.confirmer_texte", {
		"ancienne": Textes.t("maison." + ancienne), "nouvelle": Textes.t("maison." + nouvelle),
		"prix": FormatNombres.argent(DonneesMaisons.prix(nouvelle)), "duree": FormatNombres.duree(DonneesMaisons.duree_s(nouvelle))}), 26)
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(texte)
	var non := Button.new()
	non.text = Textes.t("maison.confirmer_non")
	non.custom_minimum_size = Vector2(0, 68)
	non.pressed.connect(_fermer_dialogue)
	colonne.add_child(non)
	var oui := Button.new()
	oui.text = Textes.t("maison.confirmer_oui")
	oui.custom_minimum_size = Vector2(0, 52)
	oui.add_theme_font_size_override("font_size", 22)
	oui.add_theme_color_override("font_color", Palette.DANGER)
	oui.pressed.connect(func() -> void:
		_fermer_dialogue()
		_lancer_construction(nouvelle))
	colonne.add_child(oui)
	non.grab_focus.call_deferred()


func _fermer_dialogue() -> void:
	if _dialogue != null:
		_dialogue.queue_free()
		_dialogue = null


## Échap ferme d'abord la fenêtre de confirmation, puis le constructeur.
func annuler() -> void:
	if _dialogue != null:
		_fermer_dialogue()
		return
	super.annuler()


## Réponse du serveur : succès (le jeu a déjà débité) ou refus.
func _sur_reponse(m: Dictionary) -> void:
	_attente_s = 0.0
	if str(m["t"]) == "maison_ok":
		if str(m["action"]) == "parcelle":
			_choix = -1
			_dire(Textes.t("maison.parcelle_achetee"), false)
		else:
			_dire(Textes.t("maison.chantier_lance", {"duree": FormatNombres.duree(DonneesMaisons.duree_s(str(m["maison"])))}), false)
	else:
		_dire(Protocole.texte_erreur(str(m["code"])), true)
	_actualiser()


func _dire(texte: String, erreur: bool) -> void:
	_message.text = texte
	_message.add_theme_color_override("font_color", Palette.DANGER if erreur else Palette.ARGENT)
	if erreur:
		secouer()


## Catalogue : la photo (3D), le nom, le prix, la durée et la description de la maison « id ».
func _decrire(id: String) -> void:
	_apercu.montrer(id)
	_catalogue_nom.text = Textes.t("maison." + id)
	_catalogue_infos.text = Textes.t("maison.catalogue_prix", {"prix": FormatNombres.argent(DonneesMaisons.prix(id))}) \
		+ "  ·  " + Textes.t("maison.catalogue_duree", {"duree": FormatNombres.duree(DonneesMaisons.duree_s(id))})
	_description.text = Textes.t("maison.%s.desc" % id)


func _actualiser() -> void:
	var argent := EtatJeu.portefeuille.argent
	var heure := Compte.heure_serveur_s()
	var entree := _entree()
	_caisse.text = Textes.t("maison.caisse", {"montant": FormatNombres.argent(argent)})
	if _choix >= 0 and not ReglesMaisons.entree_parcelle(Compte.maisons, _choix).is_empty():
		_choix = -1   # quelqu'un l'a achetée entre-temps
	var etat := ReglesMaisons.etat_visuel(entree, heure) if not entree.is_empty() else {}
	# Ligne d'état : ma parcelle, ma maison ou mon chantier
	if entree.is_empty():
		_etat.text = Textes.t("maison.aucune")
	elif str(etat["chantier"]) != "":
		_etat.text = Textes.t("maison.en_chantier", {"nom": Textes.t("maison." + str(etat["chantier"])), "duree": FormatNombres.duree(float(etat["reste_s"]))})
	elif str(etat["maison"]) != "":
		_etat.text = Textes.t("maison.actuelle", {"nom": Textes.t("maison." + str(etat["maison"]))})
	else:
		_etat.text = Textes.t("maison.mon_terrain", {"numero": int(entree["p"]) + 1})
	# Plan des parcelles
	_carte.maisons = Compte.maisons
	_carte.nom = Compte.nom
	_carte.choix = _choix
	_carte.queue_redraw()
	var sans_parcelle := entree.is_empty()
	_acheter.visible = sans_parcelle
	if sans_parcelle:
		if _choix >= 0:
			_acheter.text = Textes.t("maison.parcelle_libre", {"numero": _choix + 1}) + " : " + FormatNombres.argent(DonneesMaisons.prix_parcelle())
		else:
			_acheter.text = Textes.t("maison.parcelle_choisir")
		_acheter.disabled = _choix < 0
		_acheter.modulate.a = 1.0 if argent >= DonneesMaisons.prix_parcelle() else 0.55
	# Liste des maisons
	for id: String in _lignes:
		var b: Button = _lignes[id]
		var refus := ReglesMaisons.refus_construction(argent, Compte.maisons, Compte.nom, id, heure)
		var present := str(etat.get("maison", "")) == id
		var verbe := Textes.t("maison.deja") if present else (Textes.t("maison.remplacer") if str(etat.get("maison", "")) != "" else Textes.t("maison.construire"))
		b.text = Textes.t("maison.ligne", {"nom": Textes.t("maison." + id), "prix": FormatNombres.argent_compact(DonneesMaisons.prix(id)),
			"duree": FormatNombres.duree(DonneesMaisons.duree_s(id))}) + "   [" + verbe + "]"
		b.modulate.a = 1.0 if refus == "" else 0.5
		b.disabled = false


## Le plan des parcelles : une vue du dessus des deux routes et des dix parcelles, cliquable.
class CartePlan extends Control:
	signal choisie(p: int)

	const ECHELLE := 1.28   # pixels par mètre
	const LARGEUR_ROUTE_M := 8.0

	var maisons: Array[Dictionary] = []
	var nom: String = ""
	var choix: int = -1

	func _decalage(l: Vector2, lacet: float) -> Vector2:
		# Même rotation que le jeu : x' = x cos + z sin ; z' = -x sin + z cos
		return Vector2(l.x * cos(lacet) + l.y * sin(lacet), -l.x * sin(lacet) + l.y * cos(lacet))

	func _vers_ecran(m: Vector2) -> Vector2:
		return size * 0.5 + Vector2(m.x, -m.y) * ECHELLE

	func _polygone(p: int) -> PackedVector2Array:
		var e: Array = DonneesMaisons.PARCELLES[p]
		var origine := Vector2(float(e[0]), float(e[1]))
		var lacet := float(e[2])
		var l := DonneesMaisons.LARGEUR * 0.5
		var pr := DonneesMaisons.PROFONDEUR
		var pts := PackedVector2Array()
		for c: Vector2 in [Vector2(-l, 0), Vector2(l, 0), Vector2(l, pr), Vector2(-l, pr)]:
			pts.append(_vers_ecran(origine + _decalage(c, lacet)))
		return pts

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.3, 0.55, 0.3, 0.55))
		var demi := LARGEUR_ROUTE_M * 0.5 * ECHELLE
		draw_rect(Rect2(0, size.y * 0.5 - demi, size.x, demi * 2.0), Color(0.3, 0.31, 0.35))
		draw_rect(Rect2(size.x * 0.5 - demi, 0, demi * 2.0, size.y), Color(0.3, 0.31, 0.35))
		var police := get_theme_default_font()
		for p in DonneesMaisons.nombre():
			var entree := ReglesMaisons.entree_parcelle(maisons, p)
			var couleur := FenetreConstructeur.COULEUR_LIBRE
			if not entree.is_empty():
				couleur = FenetreConstructeur.COULEUR_MIENNE if str(entree["nom"]) == nom else FenetreConstructeur.COULEUR_PRISE
			if p == choix:
				couleur = FenetreConstructeur.COULEUR_CHOIX
			var pts := _polygone(p)
			draw_colored_polygon(pts, couleur)
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.1, 0.12, 0.2), 2.0)
			var centre := (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25
			draw_string(police, centre + Vector2(-8, 7), str(p + 1), HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color(0.08, 0.1, 0.18))

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for p in DonneesMaisons.nombre():
				if Geometry2D.is_point_in_polygon(event.position, _polygone(p)):
					choisie.emit(p)
					return
