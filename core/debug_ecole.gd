class_name DebugEcole
extends RefCounted
## Raccourcis de débogage et de mise en scène (menu F1, captures automatiques).
## Ils passent par les minuteurs du modèle pour que les signaux soient émis normalement.


## Fait arriver un prospect immédiatement (si la file n'est pas pleine).
static func ajouter_prospect(m: ModeleEcole) -> void:
	if m.file_prospects.size() < Equilibrage.PROSPECT_FILE_MAX:
		m.minuteur_prospect = 0.0
		m.avancer(0.001)


static func provoquer_panne(m: ModeleEcole) -> void:
	if m.eleves.is_empty():
		return
	m.minuteur_panne = 0.0
	m.avancer(0.001)


static func provoquer_dechet(m: ModeleEcole) -> void:
	if m.eleves.is_empty():
		return
	m.minuteur_dechet = 0.0
	m.avancer(0.001)


## Donne à chaque élève l'XP manquante pour être diplômé au prochain pas.
static func diplomer_tous(m: ModeleEcole) -> void:
	for cle: int in m.eleves:
		m.eleves[cle]["xp"] = Equilibrage.XP_DIPLOME
	m.avancer(0.001)


## Fait tomber la satisfaction à zéro (déchets et pannes) ; il faut au moins un élève.
static func provoquer_manifestation(m: ModeleEcole) -> void:
	for i in Equilibrage.PANNE_MAX:
		provoquer_dechet(m)
		provoquer_panne(m)
	m.satisfaction = 0.0
	m.avancer(0.001)


## Inscrit directement n élèves (installe des postes si besoin). Pour les captures.
static func inscrire(m: ModeleEcole, n: int) -> void:
	for i in n:
		if m.poste_libre() < 0:
			for p in m.nb_postes_total():
				if m.emplacement_installable(p):
					m.postes_installes[p] = true
					break
		if m.poste_libre() < 0:
			return
		m.file_prospects.append(Equilibrage.PROSPECT_PATIENCE_S)
		m.accueillir()
	# Progression variée, pour que les barres d'XP soient lisibles sur les captures
	for cle: int in m.eleves:
		m.eleves[cle]["xp"] = randf_range(0.15, 0.85) * Equilibrage.XP_DIPLOME
