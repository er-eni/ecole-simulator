class_name Deblocages
extends RefCounted
## Découverte progressive : le jeu ne propose une nouveauté qu'une fois la précédente comprise.
## Les conditions reposent sur les statistiques de la partie (communes à toutes les villes), comptées depuis la
## dernière renaissance. Les onglets et le personnel, eux, restent ouverts dès qu'on a déjà fait une renaissance.

## Statistiques remises « à zéro » pour la découverte à chaque renaissance.
const PAR_VIE: Array[String] = ["eleves_accueillis", "conforts_achetes", "eleves_diplomes", "employes_embauches",
	"agents_embauches", "salles_debloquees", "profs_embauches"]


static func _stat(stats: Dictionary, cle: String) -> float:
	return float(stats.get(cle, 0.0)) - float(stats.get("vie_" + cle, 0.0))


## Vrai après une première renaissance : les menus sont connus, les refermer empêchait d'embaucher.
static func _initie(stats: Dictionary) -> bool:
	return float(stats.get("renaissances", 0.0)) >= 1.0


## Nouvelle vie : on retient où en étaient les compteurs (les totaux, eux, ne sont pas effacés).
static func nouvelle_vie(stats: Dictionary) -> void:
	for cle: String in PAR_VIE:
		stats["vie_" + cle] = float(stats.get(cle, 0.0))


## Onglet « Améliorations » : dès le premier élève.
static func ameliorations(stats: Dictionary) -> bool:
	return _initie(stats) or _stat(stats, "eleves_accueillis") >= 1.0 or _stat(stats, "conforts_achetes") >= 1.0


## Onglet « Personnel » et agrandissements : dès le premier diplômé.
static func personnel(stats: Dictionary) -> bool:
	return _initie(stats) or _stat(stats, "eleves_diplomes") >= 1.0 or _stat(stats, "employes_embauches") >= 1.0


## Agent d'entretien : après la secrétaire.
static func agent(stats: Dictionary) -> bool:
	return _initie(stats) or _stat(stats, "employes_embauches") >= 1.0 or _stat(stats, "agents_embauches") >= 1.0


## Professeurs : après l'ouverture d'une 2e salle.
static func profs(stats: Dictionary) -> bool:
	return _initie(stats) or _stat(stats, "salles_debloquees") >= 1.0 or _stat(stats, "profs_embauches") >= 1.0


## Permis et concessionnaire : après la 2e salle et l'agent d'entretien.
static func voiture(stats: Dictionary) -> bool:
	return _stat(stats, "permis_achetes") >= 1.0 \
		or (_stat(stats, "salles_debloquees") >= 1.0 and _stat(stats, "agents_embauches") >= 1.0)


## Nombre d'équipements de confort proposés : ceux achetés et les deux suivants.
static func nb_conforts_visibles(nb_achetes: int) -> int:
	return mini(nb_achetes + 2, Equilibrage.CONFORT.size())
