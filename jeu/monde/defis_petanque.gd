class_name DefisPetanque
extends CanvasLayer
## Défis de pétanque entre joueurs en ligne : reçoit « X te défie » (Y accepte, N refuse), suit mes propres défis,
## et ouvre la partie à deux au terrain de mon quartier dès que le serveur la lance.

const COULEUR := Color(1.0, 0.85, 0.3)

var joueur: Joueur
var ecole: Node3D

var _texte: Label
var _invitation: Dictionary = {}   # {de, mise, reste}
var _attente: Dictionary = {}      # {nom, reste} : mon défi envoyé, en attente de réponse
var _message_reste: float = 0.0
var _debut: Dictionary = {}        # début de partie reçu, en attente d'une fenêtre libre
var _essais: int = 0


func _ready() -> void:
	layer = 70
	var racine := Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.theme = StyleJeu.theme
	add_child(racine)
	_texte = StyleJeu.label("", 30, COULEUR, true)
	_texte.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_texte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_texte.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_texte.offset_top = -190.0
	_texte.offset_bottom = -150.0
	_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texte.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12))
	_texte.add_theme_constant_override("outline_size", 8)
	racine.add_child(_texte)
	Compte.duel_message.connect(_sur_message)


func _process(delta: float) -> void:
	if not _invitation.is_empty():
		_invitation["reste"] = float(_invitation["reste"]) - delta
		if float(_invitation["reste"]) <= 0.0:
			_invitation = {}
	if not _attente.is_empty():
		_attente["reste"] = float(_attente["reste"]) - delta
		if float(_attente["reste"]) <= 0.0:
			_dire(Textes.t("defi.sans_reponse", {"nom": str(_attente["nom"])}))
			_attente = {}
	_message_reste -= delta
	if not _debut.is_empty():
		_essayer_de_commencer()
	_afficher()


func _afficher() -> void:
	if not _invitation.is_empty():
		var mise := float(_invitation["mise"])
		_texte.text = Textes.t("defi.recu", {"nom": str(_invitation["de"]),
			"mise": Textes.t("defi.mise", {"montant": FormatNombres.argent(mise)}) if mise > 0.0 else "",
			"oui": Parametres.nom_touche("defi_oui"), "non": Parametres.nom_touche("defi_non")})
	elif not _attente.is_empty():
		_texte.text = Textes.t("defi.envoye", {"nom": str(_attente["nom"]), "secondes": ceili(float(_attente["reste"]))})
	elif _message_reste <= 0.0:
		_texte.text = ""


func _dire(texte: String) -> void:
	_texte.text = texte
	_message_reste = 4.0


func _unhandled_input(event: InputEvent) -> void:
	if _invitation.is_empty():
		return
	if event.is_action_pressed("defi_oui"):
		get_viewport().set_input_as_handled()
		_repondre(true)
	elif event.is_action_pressed("defi_non"):
		get_viewport().set_input_as_handled()
		_repondre(false)


func _repondre(accepte: bool) -> void:
	var de := str(_invitation["de"])
	var mise := float(_invitation["mise"])
	if accepte and (not EtatJeu.portefeuille.peut_payer(mise) or ecole.get("_mini_jeu") != null):
		_dire(Textes.t("petanque.pas_assez" if not EtatJeu.portefeuille.peut_payer(mise) else "defi.pas_dispo"))
		accepte = false
		Compte.envoyer_duel(Protocole.message_defi_reponse(de, false))
		_invitation = {}
		return
	Compte.envoyer_duel(Protocole.message_defi_reponse(de, accepte))
	_invitation = {}


func _sur_message(m: Dictionary) -> void:
	match str(m.get("t", "")):
		"defi":
			if not _invitation.is_empty():
				return   # une invitation à la fois : le serveur la gardera sans réponse
			_invitation = {"de": str(m.get("de", "")), "mise": maxf(float(m.get("mise", 0.0)), 0.0),
				"reste": DonneesReseau.DEFI_DUREE_S}
		"defi_envoye":
			_attente = {"nom": str(m.get("nom", "")), "reste": DonneesReseau.DEFI_DUREE_S + 3.0}
		"defi_refuse":
			_attente = {}
			_dire(Textes.t("defi.refuse", {"nom": str(m.get("nom", ""))}))
		"defi_annule":
			if str(_invitation.get("de", "")) == str(m.get("de", "")):
				_invitation = {}
			_dire(Textes.t("defi.annule", {"nom": str(m.get("de", ""))}))
		"petanque_debut":
			var debut := Protocole.lire_debut_petanque(m)
			if not debut.is_empty():
				_attente = {}
				_invitation = {}
				_debut = debut
				_essais = 0
		"duel_erreur":
			_attente = {}
			_dire(Protocole.texte_erreur(str(m.get("code", ""))))


## La fenêtre d'une autre activité peut encore être ouverte (ex. : fin de mon propre choix de défi) : on réessaie un peu.
func _essayer_de_commencer() -> void:
	var quartier: Quartier = ecole.get("quartier")
	if quartier != null and quartier.ouvrir_petanque_duo(str(_debut["adversaire"]), int(_debut["equipe"]),
			int(_debut["graine"]), float(_debut["mise"])):
		_debut = {}
		return
	_essais += 1
	if _essais > 300:   # environ 5 secondes sans fenêtre libre : on abandonne, la partie sera annulée
		_debut = {}
		Compte.envoyer_duel(Protocole.message_petanque_quitter())
		_dire(Textes.t("defi.pas_dispo"))