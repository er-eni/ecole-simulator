extends Node
## Qualité d'affichage automatique : mesure les images par seconde et, si le jeu rame, baisse la résolution du rendu 3D,
## raccourcit les ombres et réduit le détail des personnages lointains ; remonte quand ça va mieux (voir QualiteAuto).
## Désactivable dans les options. Sans effet en mode sans affichage (tests, serveur).

signal niveau_change(niveau: int)

## Part des distances de détail des personnages (voir Personnage._regler_detail).
var facteur_lod: float = 1.0

var logique := QualiteAuto.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not Parametres.qualite_auto:
		if logique.niveau != 0:
			logique.reinitialiser()
			appliquer(0)
		return
	if logique.echantillon(delta):
		appliquer(logique.niveau)


## Applique un niveau (0 à 3) : résolution du rendu, ombres du soleil, détail des personnages.
func appliquer(niveau: int) -> void:
	niveau = clampi(niveau, 0, QualiteAuto.NIVEAU_MAX)
	get_tree().root.scaling_3d_scale = Equilibrage.QUALITE_ECHELLE_3D[niveau]
	facteur_lod = Equilibrage.QUALITE_FACTEUR_LOD[niveau]
	regler_soleil(niveau)
	niveau_change.emit(niveau)


## Les ombres du soleil (groupe « soleil ») : portée réduite, puis supprimées au dernier niveau.
func regler_soleil(niveau: int) -> void:
	var part: float = Equilibrage.QUALITE_PORTEE_OMBRES[clampi(niveau, 0, QualiteAuto.NIVEAU_MAX)]
	for n: Node in get_tree().get_nodes_in_group("soleil"):
		var soleil := n as DirectionalLight3D
		if soleil == null:
			continue
		if not soleil.has_meta("portee_ombre"):
			soleil.set_meta("portee_ombre", soleil.directional_shadow_max_distance)
			soleil.set_meta("ombre_voulue", soleil.shadow_enabled)
		soleil.shadow_enabled = bool(soleil.get_meta("ombre_voulue")) and part > 0.0
		soleil.directional_shadow_max_distance = float(soleil.get_meta("portee_ombre")) * maxf(part, 0.1)
