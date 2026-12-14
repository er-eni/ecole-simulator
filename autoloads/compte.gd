extends Node
## Le compte du joueur en ligne : inscription, connexion, reprise automatique de session,
## envoi de la sauvegarde au serveur. Le mot de passe n'est jamais gardé : seul un jeton de session
## (inutilisable ailleurs, remplacé à chaque connexion) est mémorisé dans user://compte.cfg.

enum Etat { DECONNECTE, IDENTIFICATION, CONNECTE }

signal etat_change(nouvel_etat: int)
## Réponse positive du serveur (inscription, connexion ou reprise) lors d'une identification.
signal identifie
## Refus du serveur ou connexion impossible : code d'erreur (voir Protocole.texte_erreur).
signal erreur(code: String)
## Le compte a été déconnecté de force (autre session, compte supprimé…).
signal deconnecte(raison: String)
signal sauvegarde_confirmee
## Les panneaux des parcelles ont changé (arrivée, départ, nouvelle école).
signal parcelles_changees
## Positions des autres joueurs (voir Protocole.lire_joueurs).
signal joueurs_recus(liste: Array)
## Véhicules à l'arrêt des joueurs (voir "vehicules").
signal vehicules_recus
## Administrateur : tableau des joueurs reçu, ordre à appliquer tout de suite, confirmation d'une action.
signal admin_joueurs_recus(liste: Array)
signal ordre_recu(ordre: Dictionary)
signal admin_ok(action: String, nom: String, livre: bool)
## Défis et parties de pétanque à deux : tout message « defi… », « petanque_… » du serveur, tel quel
## (plus {"t": "duel_erreur", "code"} quand le serveur refuse une demande).
signal duel_message(message: Dictionary)
## Course à plusieurs : tout message « course_… » du serveur (plus {"t": "course_erreur", "code"}).
signal course_message(message: Dictionary)
## Passants partagés : un passant renversé par un joueur (l'état à la connexion est dans pnj_morts).
signal pnj_mort(numero: int, ts: float, par: String)
## Un autre joueur m'a écrasé ou touché : je suis assommé (voir Protocole.lire_pvp_assomme).
signal pvp_assomme(par: String, mode: String, duree_s: float)
## Téléphone : un message reçu, un contrat qui me vise, la réponse du serveur à mon message ou contrat.
signal sms_recu(de: String, texte: String)
signal contrat_recu(type: String, de: String, duree_s: float)
signal tel_reponse(ok: bool, genre: String, type: String, raison: String, a: String)
## Fin de ma protection (heure du serveur, en secondes) : invincible à l'arrivée et après un réveil, jusqu'à ce que j'attaque.
var protege_fin_s: float = 0.0
## Le tableau des meilleurs temps d'un circuit a changé.
signal records_changes(circuit: String)
## Les parcelles de maison ont changé (achat, début ou fin de chantier d'un joueur).
signal maisons_changees
## Les étages de la tour ont changé de mains.
signal etages_changes
## Deux véhicules viennent d'exploser : {x, y, z (monde), de, a, v} (voir Protocole.lire_explosion).
signal explosion_recue(explosion: Dictionary)
## Réponse à mon achat d'étage : {"t": "etage_ok", e, prix} ou {"t": "etage_erreur", code}.
signal etage_message(message: Dictionary)
## Un autre joueur vient de me racheter un étage.
signal etage_perdu(etage: int, par: String)
## La tour derrière le casino vient d'être percutée (ou était déjà à terre à mon arrivée).
signal tour_recue
## Dernier choc contre la tour : {h, cote, px, pz, debut_ms (mes Time.get_ticks_msec)}, ou {}.
var tour: Dictionary = {}
## Réponse à une demande de visite : {p, nom, ecole, theme, etat} (voir Protocole.lire_visite).
signal visite_recue(visite: Dictionary)
## Réponse du serveur à un achat ou un chantier : {"t": "maison_ok", ...} ou {"t": "maison_erreur", "code"}.
signal maison_message(message: Dictionary)
## Passants à terre : numéro -> date de la mort (ms de l'horloge du serveur).
var pnj_morts: Dictionary = {}
## Meilleurs temps : circuit -> [{nom, temps}] (les 4 premiers).
var records: Dictionary = {}
var maisons: Array[Dictionary] = []
## Les étages occupés de la tour [{e, nom, paye}].
var etages: Array[Dictionary] = []
## {nom: [{v, pos (monde), cap}]} : les véhicules laissés par les joueurs, moi compris.
var vehicules: Dictionary = {}
## Écart entre l'horloge du serveur et la mienne, en secondes (serveur - moi).
var decalage_horloge_s: float = 0.0
## Fil de discussion LinkedIn : un nouveau message (en ligne : de n'importe quel joueur, moi compris ; hors ligne : les miens).
signal linkedin_message(message: Dictionary)
## Les derniers messages du fil, du plus ancien au plus récent.
var linkedin_fil: Array[Dictionary] = []

var etat: int = Etat.DECONNECTE
var nom: String = ""
var jeton: String = ""
## Sauvegarde reçue du serveur à la dernière identification ({} si le compte n'en a pas).
var sauvegarde_serveur: Dictionary = {}
var inactivite_jours: int = 14
## Numéro de ma parcelle (-1 : pas de parcelle) et panneaux de toutes les parcelles occupées.
var parcelle: int = -1
var parcelles: Array[Dictionary] = []
## Ce compte est l'administrateur (décidé par le serveur, qui vérifie chaque action).
var est_admin: bool = false
## Ordres de l'administrateur reçus hors partie (joueur absent) : appliqués dès que la partie démarre.
var ordres_en_attente: Array[Dictionary] = []
## Message à montrer sur le menu principal après une déconnexion forcée.
var message_menu: String = ""

var _en_attente: Dictionary = {}
var _derniere_donnees: Dictionary = {}
var _a_envoyer: bool = false
var _depuis_envoi: float = 1000.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Reseau.etat_change.connect(_sur_etat_reseau)
	Reseau.message_recu.connect(_sur_message)
	Reseau.echec_connexion.connect(_sur_echec_connexion)
	jeton = _lire_session()["jeton"]


func _process(delta: float) -> void:
	_depuis_envoi += delta / maxf(Engine.time_scale, 0.001)
	# Sauvegarde mise de côté par la limite de fréquence : elle part dès que possible.
	if _a_envoyer and etat == Etat.CONNECTE and Reseau.etat == Reseau.Etat.CONNECTE \
			and _depuis_envoi >= DonneesReseau.ENVOI_SAUVEGARDE_MIN_S:
		envoyer_sauvegarde(_derniere_donnees, true)


## Nom et jeton mémorisés pour la connexion automatique ({"nom": "", "jeton": ""} si aucun).
func _lire_session() -> Dictionary:
	var c := ConfigFile.new()
	if c.load(DonneesReseau.FICHIER_SESSION) != OK:
		return {"nom": "", "jeton": ""}
	return {"nom": str(c.get_value("compte", "nom", "")), "jeton": str(c.get_value("compte", "jeton", ""))}


func _ecrire_session() -> void:
	var c := ConfigFile.new()
	if jeton != "":
		c.set_value("compte", "nom", nom)
		c.set_value("compte", "jeton", jeton)
	c.save(DonneesReseau.FICHIER_SESSION)


## Vrai quand la partie se joue en ligne, sur ma parcelle de la carte partagée.
func en_ligne_actif() -> bool:
	return etat == Etat.CONNECTE and parcelle >= 0


func nom_memorise() -> String:
	return str(_lire_session()["nom"])


func session_memorisee() -> bool:
	return Reseau.configure() and jeton != ""


func inscrire(p_nom: String, mdp: String, code: String) -> void:
	_identifier(Protocole.message_inscription(p_nom, mdp, code))


func connecter_compte(p_nom: String, mdp: String) -> void:
	_identifier(Protocole.message_connexion(p_nom, mdp))


## Connexion avec le jeton mémorisé (sans mot de passe).
func reprendre() -> void:
	_identifier(Protocole.message_reprise(jeton))


func _identifier(message: Dictionary) -> void:
	_en_attente = message
	_changer_etat(Etat.IDENTIFICATION)
	if Reseau.etat == Reseau.Etat.CONNECTE:
		_envoyer_en_attente()
	else:
		Reseau.demarrer()


func _envoyer_en_attente() -> void:
	if _en_attente.is_empty():
		return
	var message := _en_attente
	_en_attente = {}
	Reseau.envoyer(message)


## Déconnexion voulue par le joueur : le jeton mémorisé est oublié.
func deconnecter() -> void:
	nom = ""
	jeton = ""
	sauvegarde_serveur = {}
	_oublier_monde()
	_en_attente = {}
	_a_envoyer = false
	_ecrire_session()
	Reseau.arreter()
	Sauvegarde.utiliser_compte("")
	_changer_etat(Etat.DECONNECTE)


func _oublier_monde() -> void:
	parcelle = -1
	parcelles = []
	vehicules = {}
	etages = []
	tour = {}
	est_admin = false
	ordres_en_attente = []


## Prend (et vide) les ordres de l'administrateur arrivés pendant mon absence.
func prendre_ordres() -> Array[Dictionary]:
	var ordres := ordres_en_attente
	ordres_en_attente = []
	return ordres


## --- Pétanque à deux : envois au serveur (ignorés hors connexion) ---

func envoyer_duel(message: Dictionary) -> void:
	if etat == Etat.CONNECTE:
		Reseau.envoyer(message)


func envoyer_course(message: Dictionary) -> void:
	if etat == Etat.CONNECTE:
		Reseau.envoyer(message)


## Secondes de protection qui me restent.
func protege_reste() -> float:
	return maxf(protege_fin_s - heure_serveur_s(), 0.0)


## L'heure du serveur en secondes (les passants partagés s'en servent pour marcher tous au même endroit).
func heure_serveur_s() -> float:
	return Time.get_unix_time_from_system() + decalage_horloge_s


## Demande d'acheter la parcelle p (le jeu débite le prix quand le serveur confirme).
func acheter_parcelle(p: int) -> void:
	if etat == Etat.CONNECTE:
		Reseau.envoyer(Protocole.message_maison_parcelle(p))


## Demande de construire la maison « id » sur ma parcelle (démolit l'ancienne ; débité à la confirmation).
func construire_maison(id: String) -> void:
	if etat == Etat.CONNECTE:
		Reseau.envoyer(Protocole.message_maison_construire(id))


## Le serveur a accepté : on paie. Si l'argent a changé entre-temps, on prend tout ce qui reste.
func _sur_maison_ok(ok: Dictionary) -> void:
	if ok.is_empty():
		return
	var prix := DonneesMaisons.prix_parcelle() if str(ok["action"]) == "parcelle" else DonneesMaisons.prix(str(ok["maison"]))
	if not EtatJeu.depenser(prix):
		EtatJeu.portefeuille.argent = 0.0
	maison_message.emit({"t": "maison_ok", "action": ok["action"], "maison": ok.get("maison", ""), "p": ok.get("p", -1), "fin": ok.get("fin", 0.0)})


## Mes étages dans la tour.
func mes_etages() -> Array[int]:
	return ReglesTour.etages_de(etages, nom)


## Achète un étage libre, ou le rachète à son propriétaire. Rien n'est débité avant la confirmation du serveur.
## Renvoie la raison du refus, ou "" si la demande est partie.
func acheter_etage(e: int) -> String:
	if e < 0 or e >= ReglesTour.ETAGES:
		return "reseau.erreur.format"
	var occupant := ReglesTour.entree(etages, e)
	if not occupant.is_empty() and str(occupant["nom"]) == nom:
		return "reseau.erreur.etage_deja"
	if mes_etages().size() >= Equilibrage.TOUR_ETAGES_MAX:
		return "reseau.erreur.etage_max"
	var prix := ReglesTour.prix_achat(float(occupant.get("paye", 0.0)))
	if EtatJeu.argent < prix:
		return "bloque.argent"
	if etat == Etat.CONNECTE:
		Reseau.envoyer(Protocole.message_etage_acheter(e, prix))
	else:   # hors ligne : le marché reste dans la partie
		var liste: Array[Dictionary] = []
		for l: Dictionary in etages:
			if int(l["e"]) != e:
				liste.append(l)
		liste.append({"e": e, "nom": nom, "paye": prix})
		etages = liste
		_sur_etage_ok({"e": e, "prix": prix})
		etages_changes.emit()
	return ""


## Le serveur a accepté : on paie.
func _sur_etage_ok(ok: Dictionary) -> void:
	if ok.is_empty():
		return
	if not EtatJeu.depenser(float(ok["prix"])):
		EtatJeu.portefeuille.argent = 0.0
	etage_message.emit({"t": "etage_ok", "e": ok["e"], "prix": ok["prix"]})


## Nouvelle liste des étages : si l'un des miens a changé de mains, je le signale.
func _recevoir_etages(liste: Array[Dictionary]) -> void:
	var avant := mes_etages()
	etages = liste
	for e: int in avant:
		var occupant := ReglesTour.entree(etages, e)
		if not occupant.is_empty() and str(occupant["nom"]) != nom:
			etage_perdu.emit(e, str(occupant["nom"]))
	etages_changes.emit()


## La tour est-elle encore à terre ?
func tour_a_terre() -> bool:
	return not tour.is_empty() and Time.get_ticks_msec() - int(tour["debut_ms"]) < int(Equilibrage.TOUR_RECONSTRUCTION_S * 1000.0)


## Mon véhicule en a percuté un autre : le joueur visé ("" si c'est l'un des miens) est prévenu et tous voient l'explosion.
func signaler_choc(n: String, v: String, point_scene: Vector3) -> void:
	if etat == Etat.CONNECTE:
		Reseau.envoyer(Protocole.message_choc(n, v, MondeJeu.vers_monde(point_scene)))


## Mon appareil a percuté la tour. En ligne, c'est le serveur qui la fait tomber pour tout le monde.
func signaler_tour(h: float, cote: float, px: float, pz: float) -> void:
	if etat == Etat.CONNECTE:
		Reseau.envoyer(Protocole.message_tour_crash(h, cote, px, pz))
	elif not tour_a_terre():
		_recevoir_tour({"h": h, "cote": cote, "px": px, "pz": pz, "age_s": 0.0})


func _recevoir_tour(t: Dictionary) -> void:
	if t.is_empty():
		return
	tour = t.duplicate()
	tour["debut_ms"] = Time.get_ticks_msec() - int(float(t["age_s"]) * 1000.0)
	tour_recue.emit()


func envoyer_pnj_ecrase(numero: int) -> void:
	if etat == Etat.CONNECTE:
		Reseau.envoyer(Protocole.message_pnj_ecrase(numero))


## J'ai écrasé (« voiture ») ou touché d'une balle (« balle ») le joueur « cible ».
func envoyer_pvp(cible: String, mode: String) -> void:
	protege_fin_s = 0.0   # qui attaque n'est plus protégé (le serveur fait de même)
	if etat == Etat.CONNECTE:
		Reseau.envoyer(Protocole.message_pvp_touche(cible, mode))


## Téléphone : renvoie faux si je ne suis pas connecté (rien n'est envoyé, rien ne doit être payé).
func envoyer_sms(a: String, texte: String) -> bool:
	return etat == Etat.CONNECTE and Reseau.envoyer(Protocole.message_sms(a, texte))


func envoyer_contrat(cible: String, type: String) -> bool:
	return etat == Etat.CONNECTE and Reseau.envoyer(Protocole.message_contrat(cible, type))


func envoyer_contrat_fin(type: String) -> void:
	if etat == Etat.CONNECTE:
		Reseau.envoyer(Protocole.message_contrat_fin(type))


func envoyer_record(circuit: String, temps: float) -> void:
	if en_ligne_actif() and etat == Etat.CONNECTE:
		Reseau.envoyer(Protocole.message_record(circuit, temps))


## --- Fil LinkedIn ---

## Publie un message : en ligne, le serveur le relaie à tous (et me le renvoie) ; hors ligne, il reste chez moi.
func envoyer_linkedin(texte: String) -> void:
	var propre := Protocole.nettoyer_linkedin(texte)
	if propre == "":
		return
	if en_ligne_actif():
		Reseau.envoyer(Protocole.message_linkedin(propre))
	else:
		_recevoir_linkedin({"nom": nom if nom != "" else Textes.t("pc.linkedin_moi"), "texte": propre,
			"ts": Time.get_unix_time_from_system() * 1000.0})


func _recevoir_linkedin(message: Dictionary) -> void:
	linkedin_fil.append(message)
	if linkedin_fil.size() > DonneesReseau.LINKEDIN_HISTORIQUE_MAX:
		linkedin_fil = linkedin_fil.slice(linkedin_fil.size() - DonneesReseau.LINKEDIN_HISTORIQUE_MAX)
	linkedin_message.emit(message)


## --- Actions de l'administrateur (le serveur les refuse à tout autre compte) ---

func demander_visite(parcelle: int) -> void:
	Reseau.envoyer(Protocole.message_visite(parcelle))


func demander_joueurs() -> void:
	if est_admin:
		Reseau.envoyer(Protocole.message_admin_joueurs())


func donner_ordre(p_nom: String, ordre: Dictionary) -> void:
	if est_admin:
		Reseau.envoyer(Protocole.message_admin_ordre(p_nom, ordre))


func supprimer_joueur(p_nom: String) -> void:
	if est_admin:
		Reseau.envoyer(Protocole.message_admin_supprimer(p_nom))


func _sur_etat_reseau(nouvel_etat: int) -> void:
	# Connexion coupée pendant la partie (redémarrage du serveur, réseau) : un bandeau tourne jusqu'au retour.
	if etat == Etat.CONNECTE and Reseau.voulu:
		if nouvel_etat != Reseau.Etat.CONNECTE:
			EcranChargement.afficher_bandeau(get_tree())
	if nouvel_etat == Reseau.Etat.CONNECTE:
		if not _en_attente.is_empty():
			_envoyer_en_attente()
		elif etat == Etat.CONNECTE and jeton != "":
			# Connexion coupée puis rétablie pendant la partie : on reprend la session.
			Reseau.envoyer(Protocole.message_reprise(jeton))


func _sur_echec_connexion() -> void:
	if etat == Etat.IDENTIFICATION:
		_en_attente = {}
		_changer_etat(Etat.DECONNECTE)
		Reseau.arreter()
		erreur.emit("injoignable")


func _sur_message(m: Dictionary) -> void:
	match str(m.get("t", "")):
		"bienvenue":
			_sur_bienvenue(m)
		"erreur":
			_sur_erreur(m)
		"sauvegarde_confirmee", "sauvegarde_ok":
			sauvegarde_confirmee.emit()
		"deconnecte":
			_deconnexion_forcee(str(m.get("raison", "")))
		"parcelles":
			parcelles = Protocole.lire_parcelles(m)
			parcelles_changees.emit()
		"visite_ecole":
			visite_recue.emit(Protocole.lire_visite(m))
		"joueurs":
			joueurs_recus.emit(Protocole.lire_joueurs(m))
		"vehicules":
			vehicules = Protocole.lire_vehicules(m)
			vehicules_recus.emit()
		"ordre":
			var ordre := Protocole.lire_ordre(m.get("ordre"))
			if not ordre.is_empty():
				ordre_recu.emit(ordre)
		"defi", "defi_envoye", "defi_refuse", "defi_annule", "petanque_debut", "petanque_coup", "petanque_etat", "petanque_fin_ok":
			duel_message.emit(m)
		"course_salle", "course_depart", "course_pos", "course_arrivee_ok", "course_fin":
			course_message.emit(m)
		"pnj_etat":
			var etat_pnj := Protocole.lire_pnj_etat(m)
			if float(etat_pnj["heure"]) > 0.0:
				decalage_horloge_s = float(etat_pnj["heure"]) / 1000.0 - Time.get_unix_time_from_system()
			pnj_morts = etat_pnj["morts"]
		"pnj_mort":
			var mort := Protocole.lire_pnj_mort(m)
			if not mort.is_empty():
				pnj_morts[int(mort["id"])] = float(mort["ts"])
				pnj_mort.emit(int(mort["id"]), float(mort["ts"]), str(mort["par"]))
		"pvp_assomme":
			var coup := Protocole.lire_pvp_assomme(m)
			if not coup.is_empty():
				protege_fin_s = heure_serveur_s() + float(coup["protege_s"])
				pvp_assomme.emit(str(coup["par"]), str(coup["mode"]), float(coup["duree_s"]))
		"sms":
			var sms := Protocole.lire_sms(m)
			if not sms.is_empty():
				sms_recu.emit(str(sms["de"]), str(sms["texte"]))
		"contrat":
			var contrat := Protocole.lire_contrat(m)
			if not contrat.is_empty():
				contrat_recu.emit(str(contrat["type"]), str(contrat["de"]), float(contrat["duree_s"]))
		"tel_ok", "tel_refus":
			var tel := Protocole.lire_tel(m)
			if not tel.is_empty():
				tel_reponse.emit(str(m.get("t")) == "tel_ok", str(tel["genre"]), str(tel["type"]), str(tel["raison"]), str(tel["a"]))
		"pvp_protege":
			protege_fin_s = heure_serveur_s() + Protocole.lire_pvp_protege(m)
		"tour":
			_recevoir_tour(Protocole.lire_tour(m))
		"explosion":
			var explosion := Protocole.lire_explosion(m)
			if not explosion.is_empty():
				explosion_recue.emit(explosion)
		"etages_etat":
			_recevoir_etages(Protocole.lire_etages(m))
		"etage_ok":
			_sur_etage_ok(Protocole.lire_etage_ok(m))
		"maisons_etat":
			maisons = Protocole.lire_maisons(m)
			maisons_changees.emit()
		"maison_ok":
			_sur_maison_ok(Protocole.lire_maison_ok(m))
		"records":
			var tableau := Protocole.lire_records(m)
			if not tableau.is_empty():
				records[str(tableau["circuit"])] = tableau["liste"]
				records_changes.emit(str(tableau["circuit"]))
		"linkedin_historique":
			linkedin_fil = Protocole.lire_historique_linkedin(m)
		"linkedin_message":
			var nouveau := Protocole.lire_message_linkedin(m.get("message"))
			if not nouveau.is_empty():
				_recevoir_linkedin(nouveau)
		"admin_joueurs":
			admin_joueurs_recus.emit(Protocole.lire_joueurs_admin(m))
		"admin_ok":
			admin_ok.emit(str(m.get("action", "")), str(m.get("nom", "")), bool(m.get("livre", false)))


func _sur_bienvenue(m: Dictionary) -> void:
	var etait_connecte := etat == Etat.CONNECTE
	# Une nouvelle session : la liste des véhicules garés ne suit que s'il y en a.
	vehicules = {}
	etages = []
	vehicules_recus.emit()
	nom = str(m.get("nom", ""))
	jeton = str(m.get("jeton", ""))
	inactivite_jours = int(m.get("inactivite_jours", 14))
	parcelle = int(m.get("parcelle", -1))
	est_admin = bool(m.get("admin", false))
	ordres_en_attente.append_array(Protocole.lire_ordres(m.get("ordres")))
	var s: Variant = m.get("sauvegarde")
	sauvegarde_serveur = s if s is Dictionary else {}
	_ecrire_session()
	Sauvegarde.utiliser_compte(nom)
	_changer_etat(Etat.CONNECTE)
	EcranChargement.masquer_bandeau()
	if etait_connecte:
		# Simple reprise après une coupure : on renvoie ce qui n'est pas parti.
		if _a_envoyer:
			envoyer_sauvegarde(_derniere_donnees, true)
	else:
		identifie.emit()


func _sur_erreur(m: Dictionary) -> void:
	var code := str(m.get("code", "inconnue"))
	var pour := str(m.get("pour", ""))
	if pour.begins_with("course"):
		course_message.emit({"t": "course_erreur", "code": code, "pour": pour})
		return
	if pour.begins_with("defi") or pour.begins_with("petanque"):
		duel_message.emit({"t": "duel_erreur", "code": code, "pour": pour})
		return
	if pour.begins_with("etage_"):
		etage_message.emit({"t": "etage_erreur", "code": code})
		return
	if pour.begins_with("maison_"):
		maison_message.emit({"t": "maison_erreur", "code": code})
		return
	if pour.begins_with("admin_"):
		admin_ok.emit("erreur", Protocole.texte_erreur(code), false)
		return
	if pour == "sauvegarde":
		if code == "non_connecte":
			_deconnexion_forcee("session_expiree")
		return   # « trop_rapide », « trop_gros »… : on réessaiera à la prochaine sauvegarde
	if pour == "reprise" and (code == "session_expiree" or code == "trop_de_tentatives"):
		if code == "session_expiree":
			jeton = ""
			_ecrire_session()
		if etat == Etat.CONNECTE:
			_deconnexion_forcee(code)
			return
	if etat == Etat.IDENTIFICATION:
		_changer_etat(Etat.DECONNECTE)
	erreur.emit(code)


## Déconnexion imposée par le serveur : retour au menu, sans réécrire la sauvegarde en ligne.
## Raison « version » : le jeu a été mis à jour pendant que la page restait ouverte, on invite à la recharger.
func _deconnexion_forcee(raison: String) -> void:
	if raison == "version":
		Reseau.arreter()
		_changer_etat(Etat.DECONNECTE)
		MiseAJour.afficher(get_tree())
		return
	var etait_en_jeu := EtatJeu.partie_en_cours
	nom = ""
	jeton = ""
	sauvegarde_serveur = {}
	_oublier_monde()
	_a_envoyer = false
	_ecrire_session()
	Reseau.arreter()
	Sauvegarde.utiliser_compte("")
	_changer_etat(Etat.DECONNECTE)
	message_menu = Protocole.texte_erreur(raison) if raison != "autre_session" else Textes.t("reseau.autre_session")
	deconnecte.emit(raison)
	if etait_en_jeu:
		EtatJeu.partie_en_cours = false
		EtatJeu.emplacement = 0
		get_tree().paused = false
		get_tree().change_scene_to_file("res://ui/menu_principal/menu_principal.tscn")


## Envoie la sauvegarde au serveur (au plus une fois toutes les quelques secondes, sauf `forcer`).
func envoyer_sauvegarde(donnees: Dictionary, forcer: bool = false) -> void:
	if etat != Etat.CONNECTE:
		return
	_derniere_donnees = donnees
	if Reseau.etat != Reseau.Etat.CONNECTE:
		_a_envoyer = true
		return
	if not forcer and _depuis_envoi < DonneesReseau.ENVOI_SAUVEGARDE_MIN_S:
		_a_envoyer = true
		return
	var copie := donnees.duplicate()
	copie["version"] = MigrationsSauvegarde.VERSION_ACTUELLE
	if Reseau.envoyer(Protocole.message_sauvegarde(copie)):
		_depuis_envoi = 0.0
		_a_envoyer = false


func _changer_etat(nouvel_etat: int) -> void:
	if etat != nouvel_etat:
		etat = nouvel_etat
		if etat != Etat.CONNECTE:
			EcranChargement.masquer_bandeau()
		etat_change.emit(etat)
