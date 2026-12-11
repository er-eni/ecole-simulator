class_name EcranCompte
extends PanelContainer
## Écran de compte du menu principal : connexion, création de compte, puis accès à la partie en ligne
## (un seul bouton : rejoindre la partie en ligne). Les règles sont dans Compte et Protocole.

## Une partie est chargée : le menu peut lancer la scène de jeu.
signal partie_prete

var _contenu: VBoxContainer
var _champ_nom: LineEdit
var _champ_mdp: LineEdit
var _champ_code: LineEdit
var _bouton_valider: Button
var _etat: Label
var _inscription: bool = false
var _en_cours: bool = false
var _formulaire_visible: bool = false
var _visuel_attente: Control


func _ready() -> void:
	custom_minimum_size = Vector2(760, 0)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_contenu = VBoxContainer.new()
	_contenu.add_theme_constant_override("separation", 14)
	add_child(_contenu)
	Compte.identifie.connect(_sur_identifie)
	Compte.erreur.connect(_sur_erreur)
	if Compte.etat == Compte.Etat.CONNECTE:
		_afficher_partie()
	elif Compte.session_memorisee():
		_afficher_attente()
		Compte.reprendre()
	else:
		_afficher_formulaire()


func _process(_delta: float) -> void:
	# Serveur gratuit endormi : la connexion met du temps, on l'explique.
	if _en_cours and _etat != null and Reseau.etat == Reseau.Etat.CONNEXION \
			and Reseau.secondes_connexion > DonneesReseau.REVEIL_APRES_S:
		_etat.text = Textes.t("compte.reveil")
		_etat.add_theme_color_override("font_color", Palette.TEXTE_DOUX)


func _vider() -> void:
	for enfant in _contenu.get_children():
		enfant.queue_free()
		_contenu.remove_child(enfant)


# --- Formulaire de connexion / création ---

func _afficher_formulaire() -> void:
	_vider()
	_en_cours = false
	_formulaire_visible = true
	_contenu.add_child(StyleJeu.label(Textes.t("compte.creer") if _inscription else Textes.t("compte.connexion"), 36, Palette.ACCENT, true))
	_champ_nom = _champ(Textes.t("compte.nom"), false)
	_champ_nom.max_length = DonneesReseau.NOM_MAX
	if not _inscription and _champ_nom.text == "":
		_champ_nom.text = Compte.nom_memorise()
	_champ_mdp = _champ(Textes.t("compte.mdp"), true)
	_champ_mdp.max_length = DonneesReseau.MDP_MAX
	_champ_code = null
	if _inscription:
		_champ_code = _champ(Textes.t("compte.code"), false)
	for c: LineEdit in [_champ_nom, _champ_mdp, _champ_code]:
		if c != null:
			c.text_submitted.connect(func(_t: String) -> void: _valider())
	_contenu.add_child(StyleJeu.label(Textes.t("compte.attention_mdp"), 22, Palette.TEXTE_DOUX))
	_contenu.add_child(StyleJeu.label(Textes.t("compte.inactivite", {"jours": Compte.inactivite_jours}), 22, Palette.TEXTE_DOUX))
	_etat = StyleJeu.label("", 24, Palette.DANGER)
	_etat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contenu.add_child(_etat)
	_visuel_attente = _attente_visuelle()
	_visuel_attente.visible = false
	_contenu.add_child(_visuel_attente)
	_bouton_valider = Button.new()
	_bouton_valider.text = Textes.t("compte.creer") if _inscription else Textes.t("compte.connexion")
	_bouton_valider.custom_minimum_size = Vector2(0, 68)
	_bouton_valider.pressed.connect(_valider)
	_contenu.add_child(_bouton_valider)
	var bascule := Button.new()
	bascule.text = Textes.t("compte.vers_connexion") if _inscription else Textes.t("compte.vers_inscription")
	bascule.custom_minimum_size = Vector2(0, 52)
	bascule.add_theme_font_size_override("font_size", 22)
	bascule.pressed.connect(func() -> void:
		_inscription = not _inscription
		_afficher_formulaire())
	_contenu.add_child(bascule)
	_champ_nom.grab_focus.call_deferred()


func _champ(titre: String, secret: bool) -> LineEdit:
	_contenu.add_child(StyleJeu.label(titre, 22, Palette.TEXTE_DOUX))
	var c := LineEdit.new()
	c.secret = secret
	c.custom_minimum_size = Vector2(0, 52)
	c.add_theme_font_size_override("font_size", 28)
	_contenu.add_child(c)
	return c


func _valider() -> void:
	if _en_cours:
		return
	var nom := _champ_nom.text.strip_edges()
	var mdp := _champ_mdp.text
	if not Protocole.nom_valide(nom):
		_etat.text = Protocole.texte_erreur("nom_invalide")
		return
	if not Protocole.mdp_valide(mdp):
		_etat.text = Protocole.texte_erreur("mdp_invalide")
		return
	_en_cours = true
	_bouton_valider.disabled = true
	_visuel_attente.visible = true
	_etat.text = Textes.t("compte.connexion_en_cours")
	_etat.add_theme_color_override("font_color", Palette.TEXTE_DOUX)
	if _inscription:
		Compte.inscrire(nom, mdp, _champ_code.text.strip_edges())
	else:
		Compte.connecter_compte(nom, mdp)


func _sur_erreur(code: String) -> void:
	var texte := Protocole.texte_erreur(code)
	if not _formulaire_visible:
		_afficher_formulaire()   # la reprise automatique a échoué : formulaire normal
	_en_cours = false
	_etat.text = texte
	_etat.add_theme_color_override("font_color", Palette.DANGER)
	_bouton_valider.disabled = false
	_visuel_attente.visible = false


## Rouet et barre d'attente, centrés (connexion en cours).
func _attente_visuelle() -> Control:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 12)
	var cr := CenterContainer.new()
	cr.add_child(EcranChargement.rouet(64.0))
	colonne.add_child(cr)
	var cb := CenterContainer.new()
	cb.add_child(EcranChargement.barre(420.0, 12.0))
	colonne.add_child(cb)
	return colonne


func _sur_identifie() -> void:
	_afficher_partie()


func _afficher_attente() -> void:
	_vider()
	_formulaire_visible = false
	_en_cours = true
	_etat = StyleJeu.label(Textes.t("compte.connexion_en_cours"), 28, Palette.TEXTE_DOUX)
	_contenu.add_child(_etat)
	_contenu.add_child(_attente_visuelle())


# --- Choix de la partie, une fois connecté ---

func _afficher_partie() -> void:
	_vider()
	_formulaire_visible = false
	_en_cours = false
	_contenu.add_child(StyleJeu.label(Textes.t("compte.bonjour", {"nom": Compte.nom}), 40, Palette.ACCENT, true))
	var apercu := _apercu()
	var a_une_partie := not apercu.is_empty()
	if a_une_partie:
		_contenu.add_child(StyleJeu.label(Textes.t("menu.ecole", {"ecole": str(apercu.get("ecole", "nantes")).capitalize()}), 26))
		_contenu.add_child(StyleJeu.label(Textes.t("menu.argent", {"argent": FormatNombres.argent(float(apercu.get("argent", 0.0)))}), 26, Palette.ARGENT))
		_contenu.add_child(StyleJeu.label(Textes.t("menu.temps_jeu", {"temps": FormatNombres.duree(float(apercu.get("temps_jeu_s", 0.0)))}), 26))
	_etat = StyleJeu.label("", 24, Palette.DANGER)
	_contenu.add_child(_etat)
	# Un seul monde en ligne : pas de choix de partie, on le rejoint (la partie du compte est créée au premier passage).
	var rejoindre := Button.new()
	rejoindre.text = Textes.t("compte.rejoindre")
	rejoindre.custom_minimum_size = Vector2(0, 76)
	rejoindre.pressed.connect(_rejoindre)
	_contenu.add_child(rejoindre)
	rejoindre.grab_focus.call_deferred()
	var changer := Button.new()
	changer.text = Textes.t("compte.deconnexion")
	changer.custom_minimum_size = Vector2(0, 48)
	changer.add_theme_font_size_override("font_size", 22)
	changer.pressed.connect(func() -> void:
		Compte.deconnecter()
		_inscription = false
		_afficher_formulaire())
	_contenu.add_child(changer)


## Aperçu de la partie du compte : celle du serveur, ou à défaut la copie locale.
func _apercu() -> Dictionary:
	var serveur: Dictionary = Compte.sauvegarde_serveur
	if not serveur.is_empty() and serveur.get("apercu") is Dictionary:
		return serveur["apercu"]
	var locale := Sauvegarde.apercu(1)
	return locale if locale.get("valide", false) else {}


## Charge la partie du compte (celle du serveur, sinon la copie locale) ou en crée une pour un compte neuf.
func _rejoindre() -> void:
	# L'écran de chargement est dessiné avant le gros du travail (lecture de la sauvegarde, construction du monde).
	EcranChargement.afficher(get_tree(), "chargement.ligne")
	await get_tree().process_frame
	await get_tree().process_frame
	if not _apercu().is_empty():
		if Sauvegarde.charger_compte() == "aucune":
			EcranChargement.masquer(get_tree())
			_etat.text = Textes.t("compte.erreur_chargement")
			return
	else:
		Sauvegarde.nouvelle_partie(1)
	partie_prete.emit()