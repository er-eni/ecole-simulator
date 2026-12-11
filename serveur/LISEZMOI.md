# Serveur en ligne

Petit serveur Node.js (comptes, sauvegardes en ligne, plus tard le multijoueur). Il parle au jeu par
WebSocket, en JSON (protocole décrit en tête de `src/serveur.js`).

## Essayer en local
```powershell
powershell -ExecutionPolicy Bypass -File dev/installer_outils.ps1      # installe Node portable (tools/node)
$env:PATH = "$PWD\tools\node;$env:PATH"; cd serveur; npm install
$env:CODE_INVITATION = "essai"; npm start                              # stockage en mémoire, port 8787
```
Puis lancer le jeu avec `--serveur=ws://localhost:8787` (le jeu n'accepte que des adresses locales
en remplacement). Tests : `npm test`, ou `dev/tests.ps1` pour tout (jeu + serveur + essai de bout en bout).

## Ce que fait le serveur
Comptes et sauvegardes (v0.14), puis la carte partagée (v0.15) : chaque compte reçoit une parcelle (0 à 9) à
l'inscription, et le serveur relaie à tous les positions des joueurs connectés (messages `position`, `joueurs`,
`parcelles`, décrits en tête de `src/serveur.js`). Il ne simule rien : l'économie reste calculée dans le jeu.

## Variables d'environnement
| Nom | Rôle |
|---|---|
| `DATABASE_URL` | Base Postgres (Neon). Absente : tout reste en mémoire. |
| `CODE_INVITATION` | Code demandé à l'inscription. Absent : inscriptions fermées. |
| `ADMIN_NOM` | Nom du compte administrateur (touche F2 en jeu). Le compte de ce nom devient admin à sa connexion ; il est exempté de la purge. **Crée-le toi-même en premier**, avant de donner le code d'invitation. Absent : pas d'admin. |
| `PORT` | Port d'écoute (fourni par l'hébergeur). |
| `MAX_COMPTES` | 10 par défaut. |
| `INACTIVITE_JOURS` | 14 par défaut : au-delà, le compte et sa partie sont supprimés. |

## Déploiement (Render gratuit + Neon gratuit)
1. **Neon** (neon.tech) : créer un projet Postgres, copier l'adresse de connexion (`DATABASE_URL`).
2. **Render** (render.com) : « New > Blueprint », choisir ce dépôt (le fichier `render.yaml` décrit le service),
   puis saisir `DATABASE_URL` et `CODE_INVITATION` quand Render les demande.
3. Noter l'adresse du service (`https://….onrender.com`) : le jeu utilise la même avec `wss://` au début,
   à inscrire dans `URL_PRODUCTION` de `data/reseau.gd`, puis republier la version web.

L'offre gratuite de Render endort le serveur après 15 minutes sans connexion : la première connexion
prend alors environ une minute (le jeu l'explique au joueur).