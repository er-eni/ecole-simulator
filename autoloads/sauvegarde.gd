extends Node
## Gestion des 3 emplacements : sauvegarde automatique (30 s), à la fermeture, chargement
## sans gain à l'absence. Fichiers dans user://sauvegardes/
## (= %APPDATA%\ECOLE-BUSINESS Simulator\sauvegardes\ sous Windows, aucun droit admin requis).

signal sauvegarde_effectuee(emplacement: int, reussi: bool)

const NB_EMPLACEMENTS := 3
const DOSSIER := "user://sauvegardes"
## Nom du dossier de données avant le changement de nom du jeu (v0.13).
const ANCIEN_DOSSIER := "ENI Simulator"

var fichier: FichierSauvegarde
var _minuteur: float = 0.0
var _dernieres: Dictionary = {}   # dernière sauvegarde écrite (pour l'envoi forcé en quittant)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_reprendre_ancien_dossier()
	fichier = FichierSauvegarde.new(DOSSIER)
	# On intercepte la fermeture de la fenêtre pour sauvegarder avant de quitter.
	get_tree().set_auto_accept_quit(false)
	if "--verification" in OS.get_cmdline_user_args():
		_verifier_installation.call_deferred()


## Le jeu a changé de nom, donc de dossier de données : on recopie une seule fois les sauvegardes et
## les options de l'ancien dossier (Windows de bureau seulement) si le nouveau n'en a pas encore.
func _reprendre_ancien_dossier() -> void:
	if OS.has_feature("web") or not OS.has_feature("windows") or OS.get_environment("APPDATA") == "":
		return
	var nouveau := ProjectSettings.globalize_path("user://")
	var ancien := OS.get_environment("APPDATA").path_join(ANCIEN_DOSSIER)
	if not DirAccess.dir_exists_absolute(ancien.path_join("sauvegardes")) \
			or DirAccess.dir_exists_absolute(nouveau.path_join("sauvegardes")):
		return
	DirAccess.make_dir_recursive_absolute(nouveau.path_join("sauvegardes"))
	for nom: String in DirAccess.get_files_at(ancien.path_join("sauvegardes")):
		DirAccess.copy_absolute(ancien.path_join("sauvegardes").path_join(nom), nouveau.path_join("sauvegardes").path_join(nom))
	if FileAccess.file_exists(ancien.path_join("parametres.cfg")) and not FileAccess.file_exists(nouveau.path_join("parametres.cfg")):
		DirAccess.copy_absolute(ancien.path_join("parametres.cfg"), nouveau.path_join("parametres.cfg"))


## Auto-vérification d'un exe exporté : écrit deux fois puis relit une sauvegarde de test
## dans user://verification (jamais dans les vraies parties), consigne le résultat, quitte.
## Usage : "ECOLE-BUSINESS Simulator.exe" --headless -- --verification
func _verifier_installation() -> void:
	var f := FichierSauvegarde.new("user://verification")
	var ok := f.ecrire(1, {"horodatage": 0.0, "etat": {"argent": 42.0}}) == OK
	ok = ok and f.ecrire(1, {"horodatage": 0.0, "etat": {"argent": 43.0}}) == OK
	var r := f.lire(1)
	ok = ok and bool(r["ok"]) and is_equal_approx(float(r["donnees"]["etat"]["argent"]), 43.0)
	ok = ok and FileAccess.file_exists(f.chemin_bak(1))
	f.supprimer(1)
	# La scène de jeu complète (école, modèles CC0, personnages) se charge-t-elle dans l'exe ?
	EtatJeu.demarrer_partie_temporaire()
	DebugEcole.inscrire(EtatJeu.ecole(), 2)
	var jeu := (load("res://jeu/jeu.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(jeu)
	for i in 5:
		await get_tree().process_frame
	var ecole: Node = jeu.get("ecole")
	var personnages := ecole.find_children("*", "Personnage", true, false).size() if ecole != null else 0
	var scene_ok := ecole != null and ecole.get_child_count() > 100 and personnages == 2 + Equilibrage.PASSANTS_NOMBRE
	jeu.queue_free()
	EtatJeu.reinitialiser()
	var rapport := FileAccess.open("user://verification/resultat.txt", FileAccess.WRITE)
	ok = ok and scene_ok
	if rapport != null:
		rapport.store_line("resultat=%s" % ("OK" if ok else "ECHEC"))
		rapport.store_line("scene_jeu=%s (%d personnages)" % ["OK" if scene_ok else "ECHEC", personnages])
		rapport.store_line("dossier=%s" % f.dossier)
		rapport.store_line("date=%s" % Time.get_datetime_string_from_system())
		rapport.close()
	get_tree().quit(0 if ok else 1)


func _process(delta: float) -> void:
	if not EtatJeu.partie_en_cours or EtatJeu.emplacement <= 0:
		return
	_minuteur += delta / maxf(Engine.time_scale, 0.001)   # temps réel, même en accéléré
	if _minuteur >= Equilibrage.AUTOSAVE_INTERVALLE_S:
		sauvegarder()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if EtatJeu.partie_en_cours:
			sauvegarder()
		get_tree().quit()


## Sauvegarde la partie en cours dans son emplacement. Renvoie true si réussi.
func sauvegarder() -> bool:
	_minuteur = 0.0
	if EtatJeu.emplacement <= 0:
		return false
	var donnees := {
		"horodatage": Time.get_unix_time_from_system(),
		"apercu": {
			"ecole": EtatJeu.ecole_actuelle,
			"argent": EtatJeu.argent,
			"temps_jeu_s": EtatJeu.temps_jeu_s,
			"date": Time.get_datetime_string_from_system(false, true),
		},
		"etat": EtatJeu.vers_dictionnaire(),
	}
	_dernieres = donnees
	var erreur := fichier.ecrire(EtatJeu.emplacement, donnees)
	if erreur != OK:
		push_error("Échec de la sauvegarde (emplacement %d) : %s" % [EtatJeu.emplacement, error_string(erreur)])
	else:
		Compte.envoyer_sauvegarde(donnees)   # copie en ligne si le joueur est connecté à son compte
	sauvegarde_effectuee.emit(EtatJeu.emplacement, erreur == OK)
	return erreur == OK


func nouvelle_partie(emplacement: int) -> void:
	fichier.supprimer(emplacement)
	EtatJeu.reinitialiser()
	EtatJeu.emplacement = emplacement
	EtatJeu.partie_en_cours = true
	sauvegarder()


## Charge un emplacement Aucun gain n'est versé pour le temps passé hors du jeu. Renvoie false si illisible.
func charger(emplacement: int) -> bool:
	var res := fichier.lire(emplacement)
	if not res["ok"]:
		return false
	var donnees: Dictionary = res["donnees"]
	var etat: Dictionary = donnees["etat"]
	EtatJeu.depuis_dictionnaire(etat)
	EtatJeu.emplacement = emplacement
	EtatJeu.partie_en_cours = true
	EtatJeu.source_chargement = str(res["source"])
	_minuteur = 0.0

	return true


## Dossier des sauvegardes : celui du compte en ligne connecté, sinon le dossier du mode solo.
func utiliser_compte(nom: String) -> void:
	var dossier := DOSSIER if nom == "" else DonneesReseau.DOSSIER_COMPTES.path_join(nom.to_lower())
	if fichier == null or fichier.dossier != ProjectSettings.globalize_path(dossier):
		fichier = FichierSauvegarde.new(dossier)


## À la connexion au compte : garde la plus récente des deux sauvegardes (locale du compte, ou celle
## du serveur), la charge et renvoie « locale », « serveur » ou « aucune » (compte sans partie).
func charger_compte() -> String:
	var lue := fichier.lire(1)
	var locale: Dictionary = lue["donnees"] if lue["ok"] else {}
	var serveur: Dictionary = {}
	if not Compte.sauvegarde_serveur.is_empty():
		serveur = MigrationsSauvegarde.migrer(Compte.sauvegarde_serveur)
	var choix := Protocole.choisir_sauvegarde(locale, serveur)
	match choix:
		"serveur":
			if fichier.ecrire(1, serveur) != OK:
				return "aucune"
			charger(1)
		"locale":
			charger(1)
			sauvegarder()   # la copie en ligne est en retard : on la met à jour
	return choix


## Aperçus des parties du mode solo (3 emplacements), pour les importer dans un compte.
func apercus_solo() -> Array[Dictionary]:
	var solo := FichierSauvegarde.new(DOSSIER)
	var liste: Array[Dictionary] = []
	for i in range(1, NB_EMPLACEMENTS + 1):
		var a := solo.apercu(i)
		if a.get("valide", false):
			a["emplacement"] = i
			liste.append(a)
	return liste


## Recopie une partie du mode solo dans le compte connecté (qui ne doit pas déjà en avoir une).
func importer_solo(emplacement: int) -> bool:
	var lue := FichierSauvegarde.new(DOSSIER).lire(emplacement)
	if not lue["ok"] or fichier.ecrire(1, lue["donnees"]) != OK:
		return false
	if not charger(1):
		return false
	sauvegarder()
	return true


## Quitte la partie en cours (retour au menu) après une dernière sauvegarde.
func quitter_partie() -> void:
	if EtatJeu.partie_en_cours:
		sauvegarder()
		Compte.envoyer_sauvegarde(_dernieres, true)
	EtatJeu.partie_en_cours = false
	EtatJeu.emplacement = 0


func apercu(emplacement: int) -> Dictionary:
	return fichier.apercu(emplacement)


func supprimer(emplacement: int) -> void:
	fichier.supprimer(emplacement)
