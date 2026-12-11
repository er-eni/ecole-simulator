extends Node
## Essai de bout en bout du mode en ligne : un vrai serveur local, les vrais autoloads Reseau et Compte.
## Lancé par dev/essai_serveur.ps1 (qui démarre le serveur sur le port 8799 avec le code « essai »).
## Étapes : inscription, sauvegarde en ligne, reconnexion avec relecture depuis le serveur,
## mauvais mot de passe, reprise de session après une coupure, présence d'un second joueur.

const NOM := "Testeur"
const MDP := "motdepasse"
const CODE := "essai"

var _echecs: int = 0


func _ready() -> void:
	# Jamais dans les vraies sauvegardes : tout se passe sous le dossier du compte « Testeur ».
	await get_tree().process_frame
	_lancer.call_deferred()


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		_echecs += 1
		print("ÉCHEC : ", message)


## Attend qu'un signal (sans argument ou avec un seul) soit émis, au plus `delai` secondes.
func _attendre(signal_attendu: Signal, delai: float = 15.0) -> bool:
	var etat := {"ok": false}
	var cb := func(_a: Variant = null) -> void: etat["ok"] = true
	signal_attendu.connect(cb)
	var ecoule := 0.0
	while not etat["ok"] and ecoule < delai:
		await get_tree().process_frame
		ecoule += get_process_delta_time()
	signal_attendu.disconnect(cb)
	return etat["ok"]


func _lancer() -> void:
	_verifier(Reseau.configure(), "le serveur de l'essai est configuré (--serveur=…)")
	if not Reseau.configure():
		get_tree().quit(1)
		return
	# Compte neuf à chaque essai : on part d'un dossier local vide.
	Sauvegarde.utiliser_compte(NOM)
	Sauvegarde.fichier.supprimer(1)
	Sauvegarde.utiliser_compte("")

	# 1. Inscription
	Compte.inscrire(NOM, MDP, CODE)
	_verifier(await _attendre(Compte.identifie, 20.0), "inscription acceptée")
	_verifier(Compte.etat == Compte.Etat.CONNECTE and Compte.nom == NOM, "compte connecté sous le bon nom")
	_verifier(Compte.sauvegarde_serveur.is_empty(), "un compte neuf n'a pas de sauvegarde")
	_verifier(Compte.jeton != "", "un jeton de session a été reçu")
	_verifier(Compte.parcelle == 0 and Compte.en_ligne_actif(), "première parcelle attribuée")

	# 2. Partie et sauvegarde en ligne
	Sauvegarde.nouvelle_partie(1)
	_verifier(await _attendre(Compte.sauvegarde_confirmee, 10.0), "sauvegarde de départ confirmée par le serveur")
	EtatJeu.ajouter_argent(1234.0)
	var argent := EtatJeu.argent
	Sauvegarde.sauvegarder()
	_verifier(await _attendre(Compte.sauvegarde_confirmee, 12.0), "seconde sauvegarde confirmée (envoi différé)")

	# 3. Autre appareil : on efface la copie locale et on se reconnecte avec le mot de passe
	Sauvegarde.fichier.supprimer(1)
	Compte.deconnecter()
	_verifier(Compte.etat == Compte.Etat.DECONNECTE and Compte.jeton == "", "déconnecté, jeton oublié")
	Compte.connecter_compte(NOM, MDP)
	_verifier(await _attendre(Compte.identifie, 20.0), "reconnexion par mot de passe")
	_verifier(not Compte.sauvegarde_serveur.is_empty(), "la sauvegarde revient du serveur")
	EtatJeu.reinitialiser()
	_verifier(Sauvegarde.charger_compte() == "serveur", "la partie est chargée depuis le serveur")
	_verifier(is_equal_approx(EtatJeu.argent, argent), "l'argent est retrouvé (%s attendu, %s obtenu)" % [argent, EtatJeu.argent])

	# 4. Mauvais mot de passe
	Compte.deconnecter()
	var code_erreur := {"v": ""}
	Compte.erreur.connect(func(c: String) -> void: code_erreur["v"] = c, CONNECT_ONE_SHOT)
	Compte.connecter_compte(NOM, "pas-le-bon")
	await _attendre(Compte.erreur, 20.0)
	_verifier(code_erreur["v"] == "identifiants", "mauvais mot de passe refusé (%s)" % code_erreur["v"])

	# 5. Coupure puis reprise automatique de la session
	Compte.connecter_compte(NOM, MDP)
	_verifier(await _attendre(Compte.identifie, 20.0), "connexion de nouveau")
	var jeton := Compte.jeton
	Reseau.arreter()
	_verifier(Reseau.etat == Reseau.Etat.HORS_LIGNE, "connexion coupée")
	Reseau.demarrer()
	_verifier(await _attendre(Reseau.etat_change, 20.0) and Reseau.etat != Reseau.Etat.HORS_LIGNE, "reconnexion automatique")
	await get_tree().create_timer(1.5).timeout
	Compte.envoyer_sauvegarde(Sauvegarde._dernieres, true)
	_verifier(await _attendre(Compte.sauvegarde_confirmee, 10.0), "sauvegarde acceptée après la reprise de session")
	_verifier(Compte.etat == Compte.Etat.CONNECTE and Compte.jeton == jeton, "toujours connecté avec le même jeton")

	# 6. Présence : un second joueur arrive, prend la parcelle suivante et se déplace
	await _essai_presence()

	# 8. Pétanque à deux (le vrai client contre un second client brut) — après l'admin, qui crée « Rival »
	# 7. Administrateur : « Testeur » est le compte ADMIN_NOM du serveur de l'essai
	await _essai_admin()
	await _essai_duel()
	await _essai_course()
	await _essai_monde()

	Compte.deconnecter()
	print("ESSAI SERVEUR OK" if _echecs == 0 else "ESSAI SERVEUR : %d échec(s)" % _echecs)
	get_tree().quit(0 if _echecs == 0 else 1)


## Un second client (WebSocket brut) s'inscrit, bouge, puis part : le vrai client doit tout voir.
func _essai_presence() -> void:
	var autre := WebSocketPeer.new()
	autre.connect_to_url(Reseau.url)
	var bienvenue := await _lire_jusqu(autre, "bienvenue", Protocole.message_inscription("Compagnon", MDP, CODE))
	_verifier(not bienvenue.is_empty() and int(bienvenue.get("parcelle", -1)) == 1, "le second joueur reçoit la parcelle 1")

	var vus := {"liste": []}
	var cb := func(liste: Array) -> void: vus["liste"] = liste
	Compte.joueurs_recus.connect(cb)
	autre.send_text(JSON.stringify(Protocole.message_position(150.0, 0.0, 12.0, 0.5, "")))
	var delai := 0.0
	while vus["liste"].is_empty() and delai < 8.0:
		autre.poll()
		await get_tree().process_frame
		delai += get_process_delta_time()
	Compte.joueurs_recus.disconnect(cb)
	var trouve := false
	for j: Dictionary in vus["liste"]:
		if j["nom"] == "Compagnon" and j["parcelle"] == 1 and is_equal_approx(float(j["x"]), 150.0) and is_equal_approx(float(j["z"]), 12.0):
			trouve = true
	_verifier(trouve, "la position du second joueur est reçue (%s)" % [vus["liste"]])

	var noms_en_ligne: Array[String] = []
	for p: Dictionary in Compte.parcelles:
		if p["en_ligne"]:
			noms_en_ligne.append(p["nom"])
	_verifier(noms_en_ligne.has("Compagnon") and noms_en_ligne.has(NOM), "les deux panneaux sont en ligne (%s)" % [noms_en_ligne])

	var change := {"ok": false}
	var cb_parcelles := func() -> void: change["ok"] = true
	Compte.parcelles_changees.connect(cb_parcelles)
	autre.close()
	delai = 0.0
	while not change["ok"] and delai < 10.0:
		autre.poll()   # la fermeture ne part que si on continue de servir le client brut
		await get_tree().process_frame
		delai += get_process_delta_time()
	Compte.parcelles_changees.disconnect(cb_parcelles)
	_verifier(change["ok"], "le départ du second joueur est signalé")
	var hors_ligne := false
	for p: Dictionary in Compte.parcelles:
		if p["nom"] == "Compagnon" and not p["en_ligne"]:
			hors_ligne = true
	_verifier(hors_ligne, "son panneau passe hors ligne")


## Lit les messages d'un client brut jusqu'à en trouver un du type voulu.
## `premier` : message à envoyer dès que la connexion est ouverte (inscription ou connexion).
func _lire_jusqu(ws: WebSocketPeer, type: String, premier: Dictionary = {}) -> Dictionary:
	var ecoule := 0.0
	var envoye := premier.is_empty()
	while ecoule < 20.0:
		ws.poll()
		if not envoye and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			ws.send_text(JSON.stringify(premier))
			envoye = true
		while ws.get_available_packet_count() > 0:
			var m: Variant = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if m is Dictionary and m.get("t", "") == type:
				return m
		await get_tree().process_frame
		ecoule += get_process_delta_time()
	return {}

## Attend la confirmation d'une action de l'administrateur : {action, nom, livre}.
func _attendre_confirmation() -> Dictionary:
	var recu := {"ok": false, "action": "", "nom": "", "livre": false}
	var cb := func(action: String, nom: String, livre: bool) -> void:
		recu["ok"] = true
		recu["action"] = action
		recu["nom"] = nom
		recu["livre"] = livre
	Compte.admin_ok.connect(cb)
	var ecoule := 0.0
	while not recu["ok"] and ecoule < 10.0:
		await get_tree().process_frame
		ecoule += get_process_delta_time()
	Compte.admin_ok.disconnect(cb)
	return recu


## Ferme un client brut et attend que le serveur l'ait remarqué (le panneau de sa parcelle passe hors ligne).
func _fermer_brut(ws: WebSocketPeer) -> void:
	var change := {"ok": false}
	var cb := func() -> void: change["ok"] = true
	Compte.parcelles_changees.connect(cb)
	ws.close()
	var ecoule := 0.0
	while not change["ok"] and ecoule < 10.0:
		ws.poll()
		await get_tree().process_frame
		ecoule += get_process_delta_time()
	Compte.parcelles_changees.disconnect(cb)


func _essai_admin() -> void:
	_verifier(Compte.est_admin, "le compte Testeur est administrateur")
	var autre := WebSocketPeer.new()
	autre.connect_to_url(Reseau.url)
	var b := await _lire_jusqu(autre, "bienvenue", Protocole.message_connexion("Compagnon", MDP))
	_verifier(b.get("admin", true) == false, "un compte ordinaire n'est pas administrateur")

	# Un compte ordinaire est refusé
	autre.send_text(JSON.stringify(Protocole.message_admin_joueurs()))
	var refus := await _lire_jusqu(autre, "erreur")
	_verifier(refus.get("code", "") == "interdit", "l'action d'administrateur est refusée à un joueur ordinaire")

	# Le tableau des joueurs
	var tableau := {"liste": []}
	var cb := func(liste: Array) -> void: tableau["liste"] = liste
	Compte.admin_joueurs_recus.connect(cb)
	Compte.demander_joueurs()
	await _attendre(Compte.admin_joueurs_recus, 8.0)
	Compte.admin_joueurs_recus.disconnect(cb)
	var noms: Array[String] = []
	for j: Dictionary in tableau["liste"]:
		noms.append(str(j["nom"]))
	_verifier(noms.has(NOM) and noms.has("Compagnon"), "le tableau liste les deux comptes (%s)" % [noms])

	# Don d'argent à un joueur présent : il reçoit l'ordre tout de suite
	Compte.donner_ordre("Compagnon", Protocole.ordre_argent(777.0))
	var conf := await _attendre_confirmation()
	_verifier(conf["action"] == "ordre" and conf["livre"], "ordre livré au joueur présent (%s)" % [conf])
	var ordre := await _lire_jusqu(autre, "ordre")
	var contenu: Dictionary = ordre.get("ordre", {})
	_verifier(contenu.get("type", "") == "argent" and is_equal_approx(float(contenu.get("montant", 0)), 777.0), "le joueur reçoit l'ordre (%s)" % [ordre])

	# Joueur absent : l'ordre l'attend, puis lui est remis une seule fois à sa connexion
	await _fermer_brut(autre)
	Compte.donner_ordre("Compagnon", Protocole.ordre_ecole("rennes"))
	conf = await _attendre_confirmation()
	_verifier(conf["action"] == "ordre" and not conf["livre"], "ordre gardé pour le joueur absent (%s)" % [conf])
	var retour := WebSocketPeer.new()
	retour.connect_to_url(Reseau.url)
	b = await _lire_jusqu(retour, "bienvenue", Protocole.message_connexion("Compagnon", MDP))
	_verifier(b.get("ordres", []) == [{"type": "ecole", "ecole": "rennes"}], "l'ordre est remis à la connexion (%s)" % [b.get("ordres")])

	# Suppression : le joueur est déconnecté et son compte disparaît
	Compte.supprimer_joueur("Compagnon")
	conf = await _attendre_confirmation()
	_verifier(conf["action"] == "supprimer", "suppression confirmée (%s)" % [conf])
	var coupure := await _lire_jusqu(retour, "deconnecte")
	_verifier(coupure.get("raison", "") == "supprime", "le joueur supprimé est déconnecté (%s)" % [coupure])
	var inconnu := WebSocketPeer.new()
	inconnu.connect_to_url(Reseau.url)
	var refus2 := await _lire_jusqu(inconnu, "erreur", Protocole.message_connexion("Compagnon", MDP))
	_verifier(refus2.get("code", "") == "identifiants", "le compte supprimé n'existe plus")
	inconnu.close()

## Attend un message de duel du type voulu reçu par le vrai client.
func _attendre_duel(type: String, delai: float = 10.0) -> Dictionary:
	var recu := {"m": {}}
	var cb := func(m: Dictionary) -> void:
		if str(m.get("t", "")) == type and recu["m"].is_empty():
			recu["m"] = m
	Compte.duel_message.connect(cb)
	var ecoule := 0.0
	while recu["m"].is_empty() and ecoule < delai:
		await get_tree().process_frame
		ecoule += get_process_delta_time()
	Compte.duel_message.disconnect(cb)
	return recu["m"]


func _essai_duel() -> void:
	var rival := WebSocketPeer.new()
	rival.connect_to_url(Reseau.url)
	var b := await _lire_jusqu(rival, "bienvenue", Protocole.message_inscription("Rival", MDP, CODE))
	_verifier(not b.is_empty(), "le rival s'inscrit")

	# Défi : le vrai client défie le rival, qui accepte
	Compte.envoyer_duel(Protocole.message_defi("Rival", 300.0))
	_verifier(not (await _attendre_duel("defi_envoye")).is_empty(), "défi envoyé")
	var defi := await _lire_jusqu(rival, "defi")
	_verifier(defi.get("de", "") == NOM and int(defi.get("mise", -1)) == 300, "le rival reçoit le défi (%s)" % [defi])
	rival.send_text(JSON.stringify(Protocole.message_defi_reponse(NOM, true)))
	var debut := Protocole.lire_debut_petanque(await _attendre_duel("petanque_debut"))
	_verifier(not debut.is_empty() and debut["adversaire"] == "Rival" and debut["equipe"] == 0 and debut["mise"] == 300.0, "le défieur reçoit le début de partie (%s)" % [debut])
	var debut_rival := Protocole.lire_debut_petanque(await _lire_jusqu(rival, "petanque_debut"))
	_verifier(not debut_rival.is_empty() and debut_rival["equipe"] == 1 and debut_rival["graine"] == debut.get("graine", -2), "même graine pour le rival")

	# Un coup du vrai client arrive chez le rival ; le rival répond avec l'état des boules
	Compte.envoyer_duel(Protocole.message_petanque_coup(0.15, 0.55, false))
	var coup := Protocole.lire_coup(await _lire_jusqu(rival, "petanque_coup"))
	_verifier(not coup.is_empty() and is_equal_approx(float(coup["angle"]), 0.15), "le rival reçoit le coup (%s)" % [coup])
	var partie := Petanque.new()
	partie.regler_graine(int(debut["graine"]))
	partie.lancer(0.15, 0.55, false)
	partie.avancer(10.0)
	rival.send_text(JSON.stringify(Protocole.message_petanque_etat(partie.etat())))
	var etat := Protocole.lire_etat_boules(await _attendre_duel("petanque_etat"))
	_verifier(etat.size() == 2, "le client reçoit l'état des boules (%s)" % [etat])

	# Fin : les deux annoncent le même score, le serveur valide
	Compte.envoyer_duel(Protocole.message_petanque_fin(7, 3))
	rival.send_text(JSON.stringify(Protocole.message_petanque_fin(7, 3)))
	var fin := Protocole.lire_fin_petanque(await _attendre_duel("petanque_fin_ok"))
	_verifier(fin["gagnant"] == 0 and fin["mise"] == 300.0 and not fin["litige"], "verdict du serveur (%s)" % [fin])

	# Une demande hors partie est refusée proprement
	Compte.envoyer_duel(Protocole.message_petanque_coup(0.0, 0.5, false))
	var erreur := await _attendre_duel("duel_erreur")
	_verifier(erreur.get("code", "") == "pas_de_partie", "coup hors partie refusé (%s)" % [erreur])
	rival.close()


## Course à plusieurs : le vrai circuit du client contre un pilote brut (délais raccourcis par dev/essai_serveur.ps1).
func _essai_course() -> void:
	var rival := WebSocketPeer.new()
	rival.connect_to_url(Reseau.url)
	var b := await _lire_jusqu(rival, "bienvenue", Protocole.message_connexion("Rival", MDP))
	_verifier(not b.is_empty(), "le pilote adverse se connecte")
	rival.send_text(JSON.stringify(Protocole.message_course_rejoindre()))
	var salle := await _lire_jusqu(rival, "course_salle")
	var noms_salle := Protocole.lire_noms(salle.get("noms"))
	_verifier(noms_salle.size() == 1 and noms_salle[0] == "Rival", "salle : le rival est seul (%s)" % [salle])

	var circuit := Circuit.new()
	circuit.course = true
	add_child(circuit)
	_verifier(circuit.voiture != null and circuit.voiture.en_conduite, "le circuit est monté, on conduit")

	# Le départ est donné aux deux, la voiture est placée sur la grille et gelée
	var depart := await _lire_jusqu(rival, "course_depart")
	var grille := Protocole.lire_noms(depart.get("noms"))
	_verifier(grille.size() == 2 and grille[0] == "Rival" and grille[1] == NOM, "grille dans l'ordre d'arrivée (%s)" % [depart])
	for i in 6:
		await get_tree().process_frame
	_verifier(circuit._phase == Circuit.Phase.FEUX and circuit.voiture.gele, "feux : voiture gelée")
	var place := CourseEnLigne.place_grille(1)
	var attendu := circuit.global_position + circuit.trace[Circuit.INDICE_DEPART] + Vector3(place.x, 0.0, place.y)
	_verifier(Vector2(circuit.voiture.global_position.x - attendu.x, circuit.voiture.global_position.z - attendu.z).length() < 1.0, "placée sur sa case de grille")

	# Les positions du rival arrivent sous forme de voiture fantôme
	var essais := 0
	while not circuit._fantomes.has("Rival") and essais < 100:
		rival.send_text(JSON.stringify(Protocole.message_course_pos(5.0, 30.0, 1.0, "kart")))
		for i in 6:
			rival.poll()
			await get_tree().process_frame
		essais += 1
	_verifier(circuit._fantomes.has("Rival"), "la voiture du rival apparaît")

	# Feux éteints : on roule ; trois tours, puis arrivée au serveur
	var libre := 0
	while circuit._phase != Circuit.Phase.COURSE and libre < 600:
		await get_tree().process_frame
		libre += 1
	_verifier(circuit._phase == Circuit.Phase.COURSE and not circuit.voiture.gele, "départ donné : on peut rouler")
	for i in 3:
		circuit._tour_termine()
	_verifier(circuit._phase == Circuit.Phase.ARRIVE, "trois tours : arrivée envoyée")
	await get_tree().create_timer(0.3).timeout
	rival.send_text(JSON.stringify(Protocole.message_course_arrivee()))
	var fin := await _lire_jusqu(rival, "course_fin")
	var classement := Protocole.lire_classement(fin.get("classement"))
	_verifier(classement.size() == 2 and classement[0]["nom"] == NOM and classement[1]["nom"] == "Rival", "classement du serveur : le vrai client gagne (%s)" % [classement])
	for i in 10:
		await get_tree().process_frame
	_verifier(circuit._phase == Circuit.Phase.FINI, "le circuit affiche la fin de course")
	_verifier(circuit._statut.text.contains(NOM), "le classement est affiché")
	circuit.queue_free()
	rival.close()

## Passants partagés, joueur contre joueur et meilleurs temps : le vrai client contre un second joueur brut.
func _essai_monde() -> void:
	var rival := WebSocketPeer.new()
	rival.connect_to_url(Reseau.url)
	var b := await _lire_jusqu(rival, "bienvenue", Protocole.message_connexion("Rival", MDP))
	_verifier(not b.is_empty(), "le second joueur se connecte (monde)")

	# Passants : le rival en renverse un, le vrai client l'apprend (et son horloge est calée sur celle du serveur)
	var recu := {"passant": -1, "par": ""}
	var cb_pnj := func(numero: int, _ts: float, par: String) -> void:
		recu["passant"] = numero
		recu["par"] = par
	Compte.pnj_mort.connect(cb_pnj)
	rival.send_text(JSON.stringify(Protocole.message_pnj_ecrase(11)))
	await _servir(rival, recu, "passant")
	Compte.pnj_mort.disconnect(cb_pnj)
	_verifier(int(recu["passant"]) == 11 and recu["par"] == "Rival", "le passant n° 11 renversé par le rival est annoncé (%s)" % [recu])
	_verifier(Compte.pnj_morts.has(11), "le passant est noté à terre")
	_verifier(absf(Compte.heure_serveur_s() - Time.get_unix_time_from_system()) < 30.0, "heure du serveur plausible")

	# Joueur contre joueur : les deux sont sur la route, le rival écrase le vrai client
	Reseau.envoyer(Protocole.message_position(10.0, 0.0, 10.0, 0.0, ""))
	rival.send_text(JSON.stringify(Protocole.message_position(12.0, 0.0, 10.0, 0.0, "")))
	for i in 30:
		rival.poll()
		await get_tree().process_frame
	var coup := {"par": "", "mode": "", "duree": 0.0}
	var cb_pvp := func(par: String, mode: String, duree: float) -> void:
		coup["par"] = par
		coup["mode"] = mode
		coup["duree"] = duree
	Compte.pvp_assomme.connect(cb_pvp)
	rival.send_text(JSON.stringify(Protocole.message_pvp_touche(NOM, "voiture")))
	await _servir(rival, coup, "par")
	Compte.pvp_assomme.disconnect(cb_pvp)
	_verifier(coup["par"] == "Rival" and coup["mode"] == "voiture" and float(coup["duree"]) > 4.0 and float(coup["duree"]) <= 5.0,
		"le vrai client est assommé par le rival (%s)" % [coup])

	# Meilleurs temps : mon tour sur la piste, puis celui du rival sur le grand circuit
	var cb_rec := func(_circuit: String) -> void: pass
	Compte.records_changes.connect(cb_rec)
	Compte.envoyer_record("piste", 29.5)
	var essais := 0
	while not (Compte.records.get("piste", []) as Array).has({"nom": NOM, "temps": 29.5}) and essais < 300:
		rival.poll()
		await get_tree().process_frame
		essais += 1
	Compte.records_changes.disconnect(cb_rec)
	_verifier((Compte.records.get("piste", []) as Array).has({"nom": NOM, "temps": 29.5}), "mon temps entre au tableau de la piste (%s)" % [Compte.records])
	await get_tree().create_timer(1.1).timeout
	rival.send_text(JSON.stringify(Protocole.message_record("grand", 70.25)))
	essais = 0
	while not (Compte.records.get("grand", []) as Array).has({"nom": "Rival", "temps": 70.25}) and essais < 300:
		rival.poll()
		await get_tree().process_frame
		essais += 1
	_verifier((Compte.records.get("grand", []) as Array).has({"nom": "Rival", "temps": 70.25}), "le temps du rival est diffusé (%s)" % [Compte.records])
	rival.close()


## Fait tourner le client brut et les images jusqu'à ce que « etat[cle] » change (au plus 8 s).
func _servir(ws: WebSocketPeer, etat: Dictionary, cle: String) -> void:
	var initial: Variant = etat[cle]
	var delai := 0.0
	while etat[cle] == initial and delai < 8.0:
		ws.poll()
		await get_tree().process_frame
		delai += get_process_delta_time()
