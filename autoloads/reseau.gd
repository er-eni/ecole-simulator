extends Node
## Connexion WebSocket au serveur en ligne : ouverture, messages JSON, ping, reconnexion automatique.
## Ne connaît pas les règles du jeu : `Compte` s'en sert pour l'identification et la sauvegarde.

enum Etat { HORS_LIGNE, CONNEXION, CONNECTE }

signal etat_change(nouvel_etat: int)
signal message_recu(message: Dictionary)
## La tentative de connexion a échoué (serveur injoignable ou délai dépassé).
signal echec_connexion

var etat: int = Etat.HORS_LIGNE
var url: String = ""
## Vrai tant qu'on veut être connecté : la connexion est alors rétablie si elle tombe.
var voulu: bool = false
## Durée de la tentative de connexion en cours (pour afficher « le serveur se réveille »).
var secondes_connexion: float = 0.0

var _ws: WebSocketPeer
var _silence: float = 0.0
var _attente: float = 0.0
var _echecs: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	url = _resoudre_url()


## Vrai si un serveur est configuré (sinon le jeu reste en solo local).
func configure() -> bool:
	return url != ""


## Adresse du serveur : celle du jeu, ou une adresse locale demandée pour les essais
## (`--serveur=ws://localhost:8787` en ligne de commande, `?serveur=…` dans la page web).
func _resoudre_url() -> String:
	var demande := ""
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with("--serveur="):
			demande = arg.trim_prefix("--serveur=")
	if demande == "" and OS.has_feature("web"):
		demande = str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('serveur') || ''"))
	if demande != "" and Protocole.adresse_locale(demande):
		return demande
	return DonneesReseau.URL_PRODUCTION


func demarrer() -> void:
	voulu = true
	if etat == Etat.HORS_LIGNE:
		_ouvrir()


func arreter() -> void:
	voulu = false
	_echecs = 0
	_attente = 0.0
	if _ws != null:
		_ws.close()
		_ws = null
	_changer_etat(Etat.HORS_LIGNE)


func envoyer(message: Dictionary) -> bool:
	if etat != Etat.CONNECTE or _ws == null:
		return false
	_silence = 0.0
	return _ws.send_text(JSON.stringify(message)) == OK


func _ouvrir() -> void:
	if url == "":
		return
	_ws = WebSocketPeer.new()
	# Une sauvegarde peut peser plusieurs centaines de ko : tampons larges.
	_ws.inbound_buffer_size = 1 << 20
	_ws.outbound_buffer_size = 1 << 20
	_ws.max_queued_packets = 256
	secondes_connexion = 0.0
	if _ws.connect_to_url(url) != OK:
		_ws = null
		_connexion_perdue()
		return
	_changer_etat(Etat.CONNEXION)


func _process(delta: float) -> void:
	if _ws == null:
		if voulu and etat == Etat.HORS_LIGNE and url != "":
			_attente -= delta
			if _attente <= 0.0:
				_ouvrir()
		return
	_ws.poll()
	match _ws.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			secondes_connexion += delta
			if secondes_connexion > DonneesReseau.DELAI_CONNEXION_S:
				_ws.close()
				_ws = null
				_connexion_perdue()
		WebSocketPeer.STATE_OPEN:
			if etat != Etat.CONNECTE:
				_echecs = 0
				_silence = 0.0
				_changer_etat(Etat.CONNECTE)
			_silence += delta
			if _silence >= DonneesReseau.PING_S:
				envoyer({"t": "ping"})
			while _ws != null and _ws.get_available_packet_count() > 0:
				_lire(_ws.get_packet().get_string_from_utf8())
		WebSocketPeer.STATE_CLOSED:
			_ws = null
			_connexion_perdue()


func _lire(texte: String) -> void:
	var json := JSON.new()
	if json.parse(texte) != OK or not (json.data is Dictionary):
		return
	var message: Dictionary = json.data
	if message.get("t", "") != "pong":
		message_recu.emit(message)


func _connexion_perdue() -> void:
	var etait_en_connexion := etat == Etat.CONNEXION
	_changer_etat(Etat.HORS_LIGNE)
	if etait_en_connexion:
		echec_connexion.emit()
	if voulu:
		_attente = DonneesReseau.RECONNEXION_S[mini(_echecs, DonneesReseau.RECONNEXION_S.size() - 1)]
		_echecs += 1


func _changer_etat(nouvel_etat: int) -> void:
	if etat != nouvel_etat:
		etat = nouvel_etat
		etat_change.emit(etat)
