extends Node
## Essai de bout en bout du mode en ligne : un vrai serveur local, les vrais autoloads Reseau et Compte.
## Lancé par dev/essai_serveur.ps1 (qui démarre le serveur sur le port 8799 avec le code « essai »).
## Étapes : inscription, sauvegarde en ligne, reconnexion avec relecture depuis le serveur,
## mauvais mot de passe, reprise de session après une coupure.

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

	Compte.deconnecter()
	print("ESSAI SERVEUR OK" if _echecs == 0 else "ESSAI SERVEUR : %d échec(s)" % _echecs)
	get_tree().quit(0 if _echecs == 0 else 1)
