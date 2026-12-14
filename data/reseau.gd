class_name DonneesReseau
extends RefCounted
## Réglages du mode en ligne (valeurs fixes, pas d'équilibrage).

## Adresse du serveur en ligne (wss://…). Vide = pas de serveur : le jeu reste en solo local,
## avec ses 3 emplacements de sauvegarde. À renseigner quand le serveur est déployé.
const URL_PRODUCTION := "wss://ecole-business-serveur.onrender.com"

## Seules adresses acceptées en remplacement (essais en local) : jamais un serveur étranger,
## sinon un lien piégé pourrait envoyer le mot de passe ailleurs.
const PREFIXES_LOCAUX: Array[String] = ["ws://localhost", "ws://127.0.0.1"]

## Règles des noms et mots de passe (identiques à serveur/src/validation.js).
const NOM_MIN := 3
const NOM_MAX := 16
const MDP_MIN := 6
const MDP_MAX := 64

## Une connexion qui dure plus que ça fait afficher « le serveur se réveille ».
const REVEIL_APRES_S := 4.0
## Abandon d'une tentative de connexion (le serveur gratuit met environ une minute à se réveiller).
const DELAI_CONNEXION_S := 90.0
## Silence maximum avant d'envoyer un ping (garde la connexion ouverte).
const PING_S := 20.0
## Attentes entre deux reconnexions automatiques.
const RECONNEXION_S: Array[float] = [1.0, 2.0, 5.0, 10.0]
## Intervalle minimum entre deux envois de sauvegarde au serveur.
const ENVOI_SAUVEGARDE_MIN_S := 5.0
## La carte partagée : une parcelle d'école par joueur (10 au maximum : la limite de comptes du serveur).
## Fil de discussion LinkedIn (identique à serveur/src/linkedin.js) : longueur d'un message, messages gardés.
const LINKEDIN_TEXTE_MAX := 200
const LINKEDIN_HISTORIQUE_MAX := 50
## Passants partagés de la carte ronde : même nombre que serveur/src/pnj.js (PNJ_NOMBRE), même parcours pour tous
## (core/parcours_pnj.gd). Largeur du balancement d'un trottoir à l'autre, autour de la route circulaire.
const PNJ_NOMBRE := 40
const PNJ_BALANCEMENT_M := 4.2
## Joueur contre joueur : durée de l'assommage et distance maximale d'un coup de voiture (identiques à serveur/src/pvp.js).
const PVP_ASSOMME_S := 5.0
const PVP_PORTEE_VOITURE_M := 9.0
## Protection d'arrivée et de réveil : invincible pendant ce temps (identique à serveur/src/pvp.js), elle s'arrête si on attaque.
const PVP_PROTECTION_S := 10.0
## Temps minimal d'un tour (secondes) pour entrer au tableau des meilleurs temps, par circuit (serveur/src/circuits.js).
const RECORDS_AFFICHES := 4
const NB_PARCELLES := 10
## La carte est ronde : le quartier commun est au centre, une route circulaire l'entoure et les 10 parcelles
## d'école sont à l'extérieur, réparties régulièrement sur un cercle de RAYON_PARCELLES mètres autour du centre.
const RAYON_PARCELLES := 160.0
## Rayon de la route (axe) : la route passe à 14 m devant l'école (PlanNantes.ROUTE_Z), et fait 6 m de large.
const RAYON_ROUTE := RAYON_PARCELLES - 14.0
const LARGEUR_ROUTE := 6.0
## Mur extérieur de la carte (haie et mur invisible). Il est loin : l'aéroport (v0.29) est à l'est, entre deux écoles.
const RAYON_MONDE := 640.0
## Centre du quartier commun dans ses propres coordonnées (les lieux sont posés de x -35 à 55, z 24 à 46).
const CENTRE_QUARTIER := Vector2(10.0, 35.0)
## Intervalle d'envoi de ma position, et vitesse de lissage des positions reçues des autres.
const ENVOI_POSITION_S := 0.1
const LISSAGE_DISTANT := 12.0
## Au-delà de cet écart (m), un joueur distant est « téléporté » plutôt que lissé.
const SAUT_DISTANT_M := 15.0
## Pétanque à deux : durée d'un défi sans réponse, et attente maximale de l'état des boules de l'adversaire.
const DEFI_DUREE_S := 30.0
const PETANQUE_ATTENTE_ETAT_S := 4.0
## Attente maximale du verdict du serveur en fin de partie.
const PETANQUE_ATTENTE_VERDICT_S := 15.0
## Fichier local gardant le jeton de session (connexion automatique).
const FICHIER_SESSION := "user://compte.cfg"
## Dossier des sauvegardes locales d'un compte (copie de secours de la sauvegarde en ligne).
const DOSSIER_COMPTES := "user://comptes"
