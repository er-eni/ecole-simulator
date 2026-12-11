// Couche réseau : serveur HTTP (page de santé) et WebSocket (le protocole du jeu, en JSON).
//
// Client -> serveur :
//   {t:"inscription", nom, mdp, code}   {t:"connexion", nom, mdp}   {t:"reprise", jeton}
//   {t:"sauvegarde", donnees}           {t:"ping"}
//   {t:"position", x, y, z, r, v}       (position dans le monde, voir presence.js)
//   Réservés à l'administrateur (compte nommé ADMIN_NOM), sinon erreur « interdit » :
//   {t:"admin_joueurs"}   {t:"admin_ordre", nom, ordre:{type:"argent",montant}|{type:"ecole",ecole}}
//   {t:"admin_supprimer", nom}
// Serveur -> client :
//   {t:"bienvenue", nom, jeton, sauvegarde, maj, inactivite_jours, parcelle, admin, ordres}   {t:"sauvegarde_ok", maj}
//   {t:"ordre", ordre}   ordre de l'administrateur à appliquer tout de suite (les absents le reçoivent dans « ordres »)
//   {t:"admin_joueurs", liste:[{nom, parcelle, ecole, admin, cree, activite, en_ligne}]}   {t:"admin_ok", action, nom, livre}
//   {t:"erreur", code}   {t:"deconnecte", raison}   {t:"pong"}
//   {t:"parcelles", liste:[{p, nom, ecole, en_ligne}]}   à chaque arrivée, départ ou changement d'école
//   {t:"joueurs", j:[[nom, parcelle, x, y, z, r, v], ...]}   10 fois par seconde tant que quelqu'un bouge

import http from "node:http";
import { WebSocketServer } from "ws";
import { ErreurJeu } from "./service.js";
import { Presence } from "./presence.js";

const DELAI_IDENTIFICATION_MS = 30_000;
const PING_MS = 25_000;
const MESSAGES_PAR_SECONDE = 30;
const SAUVEGARDE_MIN_MS = 2_000;
const DIFFUSION_MS = 100;

// Adresse du joueur. Derrière le proxy de l'hébergeur, on prend la dernière entrée de
// X-Forwarded-For (celle ajoutée par le proxy lui-même, la première pouvant être forgée).
export function adresseClient(requete) {
  const transmis = requete.headers["x-forwarded-for"];
  if (typeof transmis === "string" && transmis.trim() !== "") {
    return transmis.split(",").at(-1).trim();
  }
  return requete.socket.remoteAddress ?? "inconnue";
}

export function demarrerServeur({ config, service, journal = console }) {
  const serveurHttp = http.createServer((requete, reponse) => {
    if (requete.url === "/" || requete.url === "/sante") {
      reponse.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
      reponse.end("ECOLE-BUSINESS : serveur en ligne\n");
    } else {
      reponse.writeHead(404).end();
    }
  });
  const wss = new WebSocketServer({ server: serveurHttp, maxPayload: config.tailleMaxSauvegarde + 4096 });
  const sessions = new Map(); // id du compte -> websocket connectée
  const presence = new Presence();

  function envoyer(ws, message) {
    if (ws.readyState === ws.OPEN) ws.send(JSON.stringify(message));
  }

  function diffuser(message) {
    const texte = JSON.stringify(message);
    for (const ws of sessions.values()) {
      if (ws.readyState === ws.OPEN) ws.send(texte);
    }
  }

  // Liste des parcelles occupées (avec leur propriétaire et son école), envoyée à tous.
  async function diffuserParcelles() {
    try {
      const enLigne = new Set([...sessions.values()].map((w) => w.compte.nom));
      const liste = (await service.listerParcelles()).map((l) => ({ ...l, en_ligne: enLigne.has(l.nom) }));
      diffuser({ t: "parcelles", liste });
    } catch (erreur) {
      journal.error("Diffusion des parcelles impossible :", erreur);
    }
  }

  // Coupe la session d'un compte (suppression par l'administrateur) et libère sa place dans le monde.
  function couperSession(idCompte, raison) {
    const ws = sessions.get(idCompte);
    if (!ws) return;
    envoyer(ws, { t: "deconnecte", raison });
    sessions.delete(idCompte);
    presence.retirer(idCompte);
    ws.compte = null;
    // Un court délai laisse au message « deconnecte » le temps d'arriver avant la fermeture.
    setTimeout(() => ws.close(), 150).unref();
  }

  function ouvrirSession(ws, { compte, jeton, sauvegarde, ordres = [] }) {
    const ancienne = sessions.get(compte.id);
    if (ancienne && ancienne !== ws) {
      envoyer(ancienne, { t: "deconnecte", raison: "autre_session" });
      ancienne.compte = null;
      ancienne.close();
    }
    ws.compte = compte;
    sessions.set(compte.id, ws);
    envoyer(ws, {
      t: "bienvenue",
      nom: compte.nom,
      jeton,
      sauvegarde: sauvegarde?.donnees ?? null,
      maj: sauvegarde?.maj ?? 0,
      inactivite_jours: Math.round(config.inactiviteMs / 86_400_000),
      parcelle: compte.parcelle ?? -1,
      admin: !!compte.estAdmin,
      ordres,
    });
    diffuserParcelles();
  }

  async function traiter(ws, message) {
    const ip = ws.ip;
    switch (message.t) {
      case "ping":
        return envoyer(ws, { t: "pong" });
      case "inscription":
        return ouvrirSession(ws, await service.inscription({ nom: message.nom, mdp: message.mdp, code: message.code, ip }));
      case "connexion":
        return ouvrirSession(ws, await service.connexion({ nom: message.nom, mdp: message.mdp, ip }));
      case "reprise":
        return ouvrirSession(ws, await service.reprise({ jeton: message.jeton, ip }));
      case "sauvegarde": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const maintenant = Date.now();
        if (maintenant - ws.derniereSauvegarde < SAUVEGARDE_MIN_MS) throw new ErreurJeu("trop_rapide");
        ws.derniereSauvegarde = maintenant;
        const ecoleAvant = ws.compte.ecole;
        const maj = await service.sauvegarder(ws.compte, message.donnees);
        if (ws.compte.ecole !== ecoleAvant) diffuserParcelles();
        return envoyer(ws, { t: "sauvegarde_ok", maj });
      }
      case "position":
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        presence.placer(ws.compte, message);
        return;
      case "admin_joueurs": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const liste = await service.adminJoueurs(ws.compte);
        const enLigne = new Set([...sessions.values()].map((w) => w.compte.nom));
        return envoyer(ws, { t: "admin_joueurs", liste: liste.map((l) => ({ ...l, en_ligne: enLigne.has(l.nom) })) });
      }
      case "admin_ordre": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const { cible, ordre } = await service.adminOrdre(ws.compte, message.nom, message.ordre);
        // Présent : l'ordre part tout de suite. Absent : il attend sa prochaine connexion.
        const sessionCible = sessions.get(cible.id);
        const livre = !!sessionCible && sessionCible.readyState === sessionCible.OPEN;
        if (livre) envoyer(sessionCible, { t: "ordre", ordre });
        else await service.garderOrdre(cible, ordre);
        journal.info?.(`[admin] ${ws.compte.nom} -> ${cible.nom} : ${JSON.stringify(ordre)} (${livre ? "livré" : "en attente"})`);
        return envoyer(ws, { t: "admin_ok", action: "ordre", nom: cible.nom, livre });
      }
      case "admin_supprimer": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const cible = await service.adminSupprimer(ws.compte, message.nom);
        couperSession(cible.id, "supprime");
        journal.info?.(`[admin] ${ws.compte.nom} a supprimé le compte de ${cible.nom}`);
        diffuserParcelles();
        return envoyer(ws, { t: "admin_ok", action: "supprimer", nom: cible.nom });
      }
      default:
        throw new ErreurJeu("format");
    }
  }

  wss.on("connection", (ws, requete) => {
    ws.ip = adresseClient(requete);
    ws.compte = null;
    ws.vivant = true;
    ws.derniereSauvegarde = 0;
    ws.fenetre = { debut: Date.now(), n: 0 };
    const delai = setTimeout(() => {
      if (!ws.compte) ws.close();
    }, DELAI_IDENTIFICATION_MS);

    ws.on("pong", () => (ws.vivant = true));
    ws.on("close", () => {
      clearTimeout(delai);
      if (ws.compte && sessions.get(ws.compte.id) === ws) {
        sessions.delete(ws.compte.id);
        presence.retirer(ws.compte.id);
        diffuserParcelles();
      }
    });
    ws.on("error", () => ws.terminate());
    ws.on("message", async (brut) => {
      const maintenant = Date.now();
      if (maintenant - ws.fenetre.debut > 1000) ws.fenetre = { debut: maintenant, n: 0 };
      if (++ws.fenetre.n > MESSAGES_PAR_SECONDE) return ws.close(1008, "trop de messages");
      let message;
      try {
        message = JSON.parse(brut.toString());
        if (message === null || typeof message !== "object" || typeof message.t !== "string") throw new Error("format");
      } catch {
        return envoyer(ws, { t: "erreur", code: "format" });
      }
      try {
        await traiter(ws, message);
      } catch (erreur) {
        if (erreur instanceof ErreurJeu) {
          envoyer(ws, { t: "erreur", code: erreur.code, pour: message.t });
        } else {
          journal.error("Erreur interne :", erreur);
          envoyer(ws, { t: "erreur", code: "interne", pour: message.t });
        }
      }
    });
  });

  // Les hébergeurs coupent les connexions silencieuses : ping régulier, et on jette les mortes.
  const battement = setInterval(() => {
    for (const ws of wss.clients) {
      if (!ws.vivant) {
        ws.terminate();
        continue;
      }
      ws.vivant = false;
      ws.ping();
    }
  }, PING_MS);

  // Positions des joueurs : envoyées à tous, seulement quand quelque chose a changé.
  const diffusion = setInterval(() => {
    if (presence.sale) diffuser(presence.instantane());
  }, DIFFUSION_MS);

  return new Promise((resolve) => {
    serveurHttp.listen(config.port, () => {
      resolve({
        port: serveurHttp.address().port,
        sessions,
        async arreter() {
          clearInterval(battement);
          clearInterval(diffusion);
          for (const ws of wss.clients) ws.terminate();
          await new Promise((fin) => wss.close(fin));
          await new Promise((fin) => serveurHttp.close(fin));
        },
      });
    });
  });
}
