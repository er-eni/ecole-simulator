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
## La carte partagée : une parcelle d'école par joueur le long de la route (10 au maximum : la limite
## de comptes du serveur), espacées de PAS_PARCELLE mètres.
const NB_PARCELLES := 10
const PAS_PARCELLE := 100.0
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
