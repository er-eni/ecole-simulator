class_name FichierSauvegarde
extends RefCounted
## Lecture/écriture robuste des emplacements de sauvegarde (JSON versionné).
##
## Écriture atomique : on écrit « .tmp », on le relit pour le valider, l'ancienne sauvegarde
## devient « .bak », puis le « .tmp » est renommé. En lecture, si le fichier principal est
## illisible/corrompu, on charge automatiquement le « .bak ».

var dossier: String


func _init(p_dossier: String) -> void:
	dossier = ProjectSettings.globalize_path(p_dossier)
	DirAccess.make_dir_recursive_absolute(dossier)


func chemin(emplacement: int) -> String:
	return dossier.path_join("emplacement_%d.json" % emplacement)


func chemin_bak(emplacement: int) -> String:
	return chemin(emplacement) + ".bak"


func chemin_tmp(emplacement: int) -> String:
	return chemin(emplacement) + ".tmp"


func existe(emplacement: int) -> bool:
	return FileAccess.file_exists(chemin(emplacement)) or FileAccess.file_exists(chemin_bak(emplacement))


## Écrit les données (le champ « version » est ajouté automatiquement). Renvoie OK ou une erreur.
func ecrire(emplacement: int, donnees: Dictionary) -> Error:
	var copie := donnees.duplicate(true)
	copie["version"] = MigrationsSauvegarde.VERSION_ACTUELLE
	var texte := JSON.stringify(copie, "\t", true, true)

	var tmp := chemin_tmp(emplacement)
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(texte)
	f.flush()
	var erreur_ecriture := f.get_error()
	f.close()
	if erreur_ecriture != OK:
		return erreur_ecriture
	# Relecture de contrôle avant de remplacer quoi que ce soit.
	if decoder(tmp).is_empty():
		DirAccess.remove_absolute(tmp)
		return ERR_FILE_CORRUPT

	var principal := chemin(emplacement)
	var bak := chemin_bak(emplacement)
	if FileAccess.file_exists(principal):
		if not decoder(principal).is_empty():
			# L'ancienne sauvegarde valide devient la copie de secours.
			if FileAccess.file_exists(bak):
				DirAccess.remove_absolute(bak)
			var e1 := DirAccess.rename_absolute(principal, bak)
			if e1 != OK:
				return e1
		else:
			# Principal corrompu : on garde l'ancien .bak (valide) et on jette le principal.
			DirAccess.remove_absolute(principal)
	return DirAccess.rename_absolute(tmp, principal)


## Lit un emplacement. Renvoie {ok, donnees, source ("principal" | "bak" | ""), erreur}.
func lire(emplacement: int) -> Dictionary:
	var d := decoder(chemin(emplacement))
	if not d.is_empty():
		return {"ok": true, "donnees": d, "source": "principal", "erreur": ""}
	d = decoder(chemin_bak(emplacement))
	if not d.is_empty():
		return {"ok": true, "donnees": d, "source": "bak", "erreur": ""}
	var erreur := "absente" if not existe(emplacement) else "corrompue"
	return {"ok": false, "donnees": {}, "source": "", "erreur": erreur}


## Aperçu pour le menu : {existe, valide, ecole, argent, temps_jeu_s, date}.
func apercu(emplacement: int) -> Dictionary:
	if not existe(emplacement):
		return {"existe": false, "valide": false}
	var res := lire(emplacement)
	if not res["ok"]:
		return {"existe": true, "valide": false}
	var donnees: Dictionary = res["donnees"]
	var a: Dictionary = donnees.get("apercu", {}).duplicate()
	a["existe"] = true
	a["valide"] = true
	return a


## Supprime l'emplacement (principal, .bak et .tmp).
func supprimer(emplacement: int) -> void:
	for c: String in [chemin(emplacement), chemin_bak(emplacement), chemin_tmp(emplacement)]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


## Lit, valide et migre un fichier. Renvoie {} si absent, vide, corrompu ou incompatible.
static func decoder(chemin_fichier: String) -> Dictionary:
	if not FileAccess.file_exists(chemin_fichier):
		return {}
	var texte := FileAccess.get_file_as_string(chemin_fichier)
	if texte.strip_edges().is_empty():
		return {}
	var json := JSON.new()
	if json.parse(texte) != OK:
		return {}
	if not (json.data is Dictionary):
		return {}
	var d := MigrationsSauvegarde.migrer(json.data)
	if d.is_empty() or not (d.get("etat") is Dictionary):
		return {}
	return d
