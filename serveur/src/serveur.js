// Couche réseau : serveur HTTP (page de santé) et WebSocket (le protocole du jeu, en JSON).
//
// Client -> serveur :
//   {t:"inscription", nom, mdp, code}   {t:"connexion", nom, mdp}   {t:"reprise", jeton}
//   {t:"sauvegarde", donnees}           {t:"ping"}
// Serveur -> client :
//   {t:"bienvenue", nom, jeton, sauvegarde, maj, inactivite_jours}   {t:"sauvegarde_ok", maj}
//   {t:"erreur", code}   {t:"deconnecte", raison}   {t:"pong"}

import http from "node:http";
import { WebSocketServer } from "ws";
import { ErreurJeu } from "./service.js";

const DELAI_IDENTIFICATION_MS = 30_000;
const PING_MS = 25_000;
const MESSAGES_PAR_SECONDE = 30;
const SAUVEGARDE_MIN_MS = 2_000;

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

  function envoyer(ws, message) {
    if (ws.readyState === ws.OPEN) ws.send(JSON.stringify(message));
  }

  function ouvrirSession(ws, { compte, jeton, sauvegarde }) {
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
    });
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
        const maj = await service.sauvegarder(ws.compte, message.donnees);
        return envoyer(ws, { t: "sauvegarde_ok", maj });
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
      if (ws.compte && sessions.get(ws.compte.id) === ws) sessions.delete(ws.compte.id);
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

  return new Promise((resolve) => {
    serveurHttp.listen(config.port, () => {
      resolve({
        port: serveurHttp.address().port,
        sessions,
        async arreter() {
          clearInterval(battement);
          for (const ws of wss.clients) ws.terminate();
          await new Promise((fin) => wss.close(fin));
          await new Promise((fin) => serveurHttp.close(fin));
        },
      });
    });
  });
}
