extends SceneTree
## Simulation d'équilibrage (headless) : un joueur « moyen » joue en accéléré et on mesure
## le temps pour atteindre chaque palier. Comparer au rythme cible du GDD §6.3.
##
## godot --headless --path . -s res://outils/simulation.gd [-- --parties=8 --minutes=30]
##
## Le joueur simulé n'est pas parfait : chaque action coûte un temps réaliste (marche + maintien),
## et il ne fait qu'une chose à la fois, selon des priorités simples.

const PAS := 0.25

## École simulée (--ville=rennes…). Le joueur démarre avec de quoi la rejoindre : rien de plus.
var _ville := "nantes"

## Durée de chaque action du joueur (secondes, déplacement compris).
const DUREES := {
	"accueil": 4.0, "commande": 3.0, "installation": 10.0, "cours": 6.0, "reparation": 7.0,
	"menage": 3.5, "telephone": 9.0, "embauche": 3.0, "deblocage": 3.0, "amelioration": 3.0,
}
## Probabilité de réussir le mini-jeu du téléphone / le QTE du premier coup.
const REUSSITE_TELEPHONE := 0.8

## Paliers mesurés (dans l'ordre d'affichage) et cible du GDD.
const PALIERS := [
	["premier_poste", "1er poste acheté", ""],
	["premier_diplome", "1er diplômé", ""],
	["premier_employe", "1er employé (secrétaire)", "5–10 min"],
	["salle_2", "Salle 2 débloquée", ""],
	["ca_5000", "5 000 € gagnés au total", ""],
	["chauffage", "Chauffage", ""],
	["clim", "Climatisation", ""],
	["cours_max", "Cours au niveau max", ""],
	["premier_prof", "1er professeur", ""],
	["toutes_salles", "Toutes les salles ouvertes", ""],
	["tous_postes", "Toutes les places installées", ""],
]


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var m := a.substr(2).split("=")
			args[m[0]] = m[1]
	var nb_parties := int(args.get("parties", "8"))
	var minutes := float(args.get("minutes", "30"))
	_ville = str(args.get("ville", "nantes"))

	var resultats: Dictionary = {}
	var stats_finales: Array[String] = []
	for graine in nb_parties:
		var r := _jouer(graine, minutes * 60.0)
		for cle: String in r["paliers"]:
			if not resultats.has(cle):
				resultats[cle] = []
			resultats[cle].append(r["paliers"][cle])
		stats_finales.append(r["resume"])

	print("=== Simulation d'équilibrage : %d parties de %d min ===" % [nb_parties, int(minutes)])
	for p: Array in PALIERS:
		var temps: Array = resultats.get(p[0], [])
		var cible := ("   (cible : %s)" % p[2]) if p[2] != "" else ""
		if temps.is_empty():
			print("%-28s jamais atteint%s" % [p[1], cible])
			continue
		temps.sort()
		var moyenne := 0.0
		for t: float in temps:
			moyenne += t
		moyenne /= temps.size()
		print("%-28s moy. %-10s min %-10s max %-10s (%d/%d)%s" % [p[1], FormatNombres.duree(moyenne),
			FormatNombres.duree(temps[0]), FormatNombres.duree(temps[-1]), temps.size(), nb_parties, cible])
	print("--- Fin de partie (graine 0) : ", stats_finales[0])
	quit()


func _jouer(graine: int, duree_s: float) -> Dictionary:
	var p := Portefeuille.new()
	var stats := {}
	var m := ModeleEcole.new(_ville, p, stats)
	m.rng.seed = graine
	# Récompenses : le joueur moyen enchaîne ses actions, prend une carte et attrape un doré sur deux.
	var cartes := Cartes.new(stats)
	cartes.rng.seed = graine
	var rush := Rush.new(stats, cartes)
	m.cartes = cartes
	m.rush = rush
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine + 1000
	var paliers := {}
	var t := 0.0
	var occupe_jusqua := 0.0
	var action_en_cours := ""
	var horloge := {"t": 0.0}   # les lambdas capturent par valeur : on passe par un dictionnaire

	m.eleve_diplome.connect(func(_i: int, _p: int, _pr: float) -> void:
		if not paliers.has("premier_diplome"):
			paliers["premier_diplome"] = horloge["t"])

	var dore_vu := false
	while t < duree_s:
		m.multiplicateur_externe = rush.multiplicateur()
		rush.avancer(PAS)
		if cartes.en_attente():
			cartes.choisir(cartes.proposer()[0])
		if m.dore_restant > 0.0 and not dore_vu and hasard.randf() < 0.5:
			m.attraper_dore()
		dore_vu = m.dore_restant > 0.0
		m.avancer(PAS)
		t += PAS
		horloge["t"] = t
		if not paliers.has("toutes_salles") and not m.salles_debloquees.has(false):
			paliers["toutes_salles"] = t
		if not paliers.has("tous_postes") and not m.postes_installes.has(false):
			paliers["tous_postes"] = t
		if p.total_gagne >= 5000.0 and not paliers.has("ca_5000"):
			paliers["ca_5000"] = t
		if t < occupe_jusqua:
			continue
		# L'action précédente se termine : on applique son effet.
		_terminer(action_en_cours, m, hasard)
		if action_en_cours in ["accueil", "installation", "cours", "reparation", "menage", "telephone"]:
			rush.action()
		action_en_cours = _choisir(m, p, paliers, t)
		occupe_jusqua = t + float(DUREES.get(action_en_cours, 1.0))

	var resume := "%s gagnés, %d élèves / %d places, %d diplômés, satisfaction %d %%, réputation %.0f" % [
		FormatNombres.argent(p.total_gagne), m.nb_eleves(), m.places_totales(), m.diplomes,
		int(m.satisfaction), m.reputation]
	return {"paliers": paliers, "resume": resume}


## Choisit la prochaine action selon des priorités simples et en paie le coût immédiat.
func _choisir(m: ModeleEcole, p: Portefeuille, paliers: Dictionary, t: float) -> String:
	# Satisfaction en danger : on nettoie et on répare avant tout (sinon manifestation).
	if m.satisfaction < 20.0 or m.greve_eleves:
		if not m.dechets.is_empty():
			return "menage"
		if not m.pannes.is_empty():
			return "reparation"
	if not m.a_employe("secretaire") and p.peut_payer(m.prix_employe("secretaire")):
		m.embaucher("secretaire")
		paliers["premier_employe"] = t
		return "embauche"
	# Améliorations : le moins cher d'abord (confort ou durée des cours), puis le prof.
	var confort := ""
	for c: String in Equilibrage.CONFORT:
		if not m.a_confort(c):
			confort = c
			break
	var prix_cours := m.prix_amelioration_cours()
	if confort != "" and (prix_cours < 0.0 or m.prix_confort(confort) <= prix_cours):
		if p.peut_payer(m.prix_confort(confort)):
			m.acheter_confort(confort)
			paliers[confort] = t
			return "amelioration"
	elif prix_cours >= 0.0 and p.peut_payer(prix_cours):
		m.ameliorer_cours()
		if m.prix_amelioration_cours() < 0.0:
			paliers["cours_max"] = t
		return "amelioration"
	if m.a_employe("secretaire") and m.prix_prof() >= 0.0 and m.salles_debloquees[m.profs] and p.peut_payer(m.prix_prof()):
		m.embaucher_prof()
		if not paliers.has("premier_prof"):
			paliers["premier_prof"] = t
		return "embauche"
	if m.dechets.size() >= 3:
		return "menage"
	if m.cartons > 0 and _emplacement_libre(m) >= 0:
		return "installation"
	if not m.a_employe("secretaire") and not m.file_prospects.is_empty() and m.poste_libre() >= 0:
		return "accueil"
	for c in m.pannes:
		if c.begins_with("poste_"):
			return "reparation"
	for s in m.nb_salles():
		if not m.greve_eleves and not m.session_active(s) and m.eleves_dans_salle(s) >= 2:
			return "cours"
	if m.telephone_pret():
		return "telephone"
	var besoin_places := m.poste_libre() < 0 and not m.file_prospects.is_empty()
	if besoin_places and m.postes_commandables() > 0 and p.peut_payer(m.prix_poste()):
		m.commander_poste()
		if not paliers.has("premier_poste"):
			paliers["premier_poste"] = t
		return "commande"
	if m.a_employe("secretaire") and m.salles_debloquees.has(false):
		var salle := m.salles_debloquees.find(false)
		if p.peut_payer(m.prix_salle(salle)):
			m.debloquer_salle(salle)
			paliers["salle_2"] = t
			return "deblocage"
	if m.dechets.size() >= 3 or (m.dechets.size() > 0 and m.satisfaction < 70.0):
		return "menage"
	if not m.pannes.is_empty():
		return "reparation"
	return "attente"


## Effet de l'action quand sa durée est écoulée.
func _terminer(action: String, m: ModeleEcole, hasard: RandomNumberGenerator) -> void:
	match action:
		"accueil":
			m.accueillir()
		"installation":
			m.installer_carton(_emplacement_libre(m))
		"cours":
			for s in m.nb_salles():
				if m.lancer_session(s) == "ok":
					break
		"reparation":
			if not m.pannes.is_empty():
				var cible: String = m.pannes[0]
				for c in m.pannes:
					if c.begins_with("poste_"):
						cible = c
				m.reparer(cible)
		"menage":
			if not m.dechets.is_empty():
				m.ramasser(m.dechets[0])
		"telephone":
			if hasard.randf() < REUSSITE_TELEPHONE:
				m.signer_contrat(m.palier_max)
			else:
				m.appel_rate()


func _emplacement_libre(m: ModeleEcole) -> int:
	for i in m.nb_postes_total():
		if m.emplacement_installable(i):
			return i
	return -1
