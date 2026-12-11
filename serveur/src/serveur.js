// Couche réseau : serveur HTTP (page de santé) et WebSocket (le protocole du jeu, en JSON).
//
// Client -> serveur :
//   {t:"inscription", nom, mdp, code}   {t:"connexion", nom, mdp}   {t:"reprise", jeton}
//   {t:"sauvegarde", donnees}           {t:"ping"}
//   {t:"position", x, y, z, r, v}       (position dans le monde, voir presence.js)
//   {t:"defi", nom, mise}   {t:"defi_reponse", de, accepte}   défi de pétanque à un joueur en ligne
//   {t:"petanque_coup", angle, puissance, tir}   {t:"petanque_etat", boules:[[équipe,x,y,morte]]}
//   {t:"petanque_fin", scores:[défieur, défié]}   {t:"petanque_quitter"}
//   {t:"linkedin_envoi", texte}   un message dans le fil LinkedIn (voir linkedin.js)
//   {t:"course_rejoindre"}   {t:"course_quitter"}   {t:"course_pos", x, z, r, v}   {t:"course_arrivee"}
//   Réservés à l'administrateur (compte nommé ADMIN_NOM), sinon erreur « interdit » :
//   {t:"admin_joueurs"}   {t:"admin_ordre", nom, ordre:{type:"argent",montant}|{type:"ecole",ecole}}
//   {t:"admin_supprimer", nom}
// Serveur -> client :
//   {t:"bienvenue", nom, jeton, sauvegarde, maj, inactivite_jours, parcelle, admin, ordres}   {t:"sauvegarde_ok", maj}
//   {t:"defi", de, mise}   {t:"defi_envoye", nom}   {t:"defi_refuse", nom}   {t:"defi_annule", de}
//   {t:"petanque_debut", adversaire, equipe, graine, mise}   {t:"petanque_coup", ...}   {t:"petanque_etat", boules}
//   {t:"petanque_fin_ok", gagnant:0|1|-1, mise, scores, litige, annule, abandon}
//   {t:"course_salle", noms, depart_dans}   {t:"course_depart", tours, noms, dans}   {t:"course_pos", j:[[nom,x,z,r,v]]}
//   {t:"course_arrivee_ok", nom, rang, temps}   {t:"course_fin", classement:[{nom, rang, temps}]}   (coordonnées du circuit)
//   {t:"linkedin_historique", messages:[{nom, texte, ts}]}   à la connexion   {t:"linkedin_message", message:{nom, texte, ts}}   à tous
//   {t:"ordre", ordre}   ordre de l'administrateur à appliquer tout de suite (les absents le reçoivent dans « ordres »)
//   {t:"admin_joueurs", liste:[{nom, parcelle, ecole, admin, cree, activite, en_ligne}]}   {t:"admin_ok", action, nom, livre}
//   {t:"erreur", code}   {t:"deconnecte", raison}   {t:"pong"}
//   Les messages inscription, connexion et reprise portent v : la version du jeu. Une autre version que celle du serveur
//   reçoit {t:"deconnecte", raison:"version"} puis la connexion est fermée (le jeu propose de recharger la page).
//   {t:"parcelles", liste:[{p, nom, ecole, en_ligne}]}   à chaque arrivée, départ ou changement d'école
//   {t:"joueurs", j:[[nom, parcelle, x, y, z, r, v], ...]}   10 fois par seconde tant que quelqu'un bouge

import http from "node:http";
import { WebSocketServer } from "ws";
import { ErreurJeu } from "./service.js";
import { Presence } from "./presence.js";
import { Duels, normaliserCoup, normaliserEtat } from "./duels.js";
import { nomValide, cleNom } from "./validation.js";
import { Salle, TOURS, normaliserPositionCourse } from "./courses.js";
import { FilLinkedin } from "./linkedin.js";

const DELAI_IDENTIFICATION_MS = 30_000;
const PING_MS = 25_000;
const MESSAGES_PAR_SECONDE = 30;
const SAUVEGARDE_MIN_MS = 2_000;
const DIFFUSION_MS = 100;
// Si un joueur annonce la fin de la partie et que l'autre ne dit rien, on s'en tient à son rapport.
const ATTENTE_RAPPORT_MS = 10_000;
const COURSE_MAJ_MS = 250;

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
  const duels = new Duels();
  const linkedin = new FilLinkedin();
  const salle = new Salle(undefined, config.course);
  const positionsCourse = new Map(); // id du pilote -> [nom, x, z, cap, voiture]
  let courseSale = false;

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

  function envoyerA(idCompte, message) {
    const ws = sessions.get(idCompte);
    if (ws) envoyer(ws, message);
  }

  // Session en ligne du joueur de ce nom (ou une erreur « absent »).
  function trouverEnLigne(nom) {
    if (!nomValide(nom)) throw new ErreurJeu("format");
    const ws = [...sessions.values()].find((w) => w.compte.cle === cleNom(nom));
    if (!ws) throw new ErreurJeu("absent");
    return ws;
  }

  function envoyerAuxPilotes(message, pilotes = salle.pilotes) {
    for (const p of pilotes) envoyerA(p.id, message);
  }

  function diffuserSalle() {
    envoyerAuxPilotes({ t: "course_salle", ...salle.description() });
  }

  // Un pilote quitte la course (volontairement ou coupé).
  function quitterCourse(compte) {
    positionsCourse.delete(compte.id);
    if (salle.quitter(compte.id)) {
      courseSale = true;
      if (salle.etat === "attente") diffuserSalle();
    }
  }

  // Fait avancer la salle (départ, fin) et prévient les pilotes.
  function avancerCourse() {
    for (const ev of salle.maj()) {
      if (ev.type === "depart") {
        envoyerAuxPilotes({ t: "course_depart", tours: TOURS, noms: ev.noms, dans: ev.dans }, ev.pilotes);
        journal.info?.(`[course] départ : ${ev.noms.join(", ")}`);
      } else if (ev.type === "fin") {
        envoyerAuxPilotes({ t: "course_fin", classement: ev.classement }, ev.pilotes);
        for (const p of ev.pilotes) positionsCourse.delete(p.id);
        journal.info?.(`[course] fin : ${ev.classement.map((c) => `${c.rang || "-"}.${c.nom}`).join(" ")}`);
      }
    }
  }

  // Annonce le verdict d'une partie de pétanque aux deux joueurs.
  function annoncerFin(verdict) {
    const { partie, gagnant, scores } = verdict;
    const message = { t: "petanque_fin_ok", gagnant, mise: partie.mise, scores, litige: !!verdict.litige, annule: !!verdict.annule };
    envoyerA(partie.a.id, message);
    envoyerA(partie.b.id, message);
    journal.info?.(`[pétanque] ${partie.a.nom} - ${partie.b.nom} : ${scores.join("-")} (mise ${partie.mise})`);
  }

  // Un joueur quitte une partie ou s'en va : l'adversaire est prévenu, ses défis en attente sont retirés.
  function quitterDuel(compte) {
    for (const defi of duels.annulerDefis(compte.id)) envoyerA(defi.versId, { t: "defi_annule", de: compte.nom });
    const r = duels.quitter(compte.id);
    if (r) {
      envoyerA(r.adversaire.id, {
        t: "petanque_fin_ok", gagnant: r.gagnant, mise: r.partie.mise, scores: [0, 0], litige: false,
        annule: r.annule, abandon: true,
      });
      journal.info?.(`[pétanque] ${compte.nom} a quitté la partie contre ${r.adversaire.nom}${r.annule ? " (annulée)" : ""}`);
    }
  }

  // Coupe la session d'un compte (suppression par l'administrateur) et libère sa place dans le monde.
  function couperSession(idCompte, raison) {
    const ws = sessions.get(idCompte);
    if (!ws) return;
    envoyer(ws, { t: "deconnecte", raison });
    sessions.delete(idCompte);
    presence.retirer(idCompte);
    quitterDuel(ws.compte);
    quitterCourse(ws.compte);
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
    envoyer(ws, { t: "linkedin_historique", messages: linkedin.historique() });
    diffuserParcelles();
  }

  // Un client d'une autre version (page restée ouverte pendant une mise à jour) est déconnecté :
  // il affichera « nouvelle version, recharge la page ».
  function refuserVersion(ws) {
    envoyer(ws, { t: "deconnecte", raison: "version" });
    setTimeout(() => ws.close(), 150).unref();
  }

  async function traiter(ws, message) {
    const ip = ws.ip;
    if ((message.t === "inscription" || message.t === "connexion" || message.t === "reprise") && message.v !== config.versionJeu) {
      return refuserVersion(ws);
    }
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
      case "defi": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const cible = trouverEnLigne(message.nom);
        duels.defier(ws.compte, cible.compte, message.mise);
        envoyer(cible, { t: "defi", de: ws.compte.nom, mise: message.mise });
        return envoyer(ws, { t: "defi_envoye", nom: cible.compte.nom });
      }
      case "defi_reponse": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const defieur = trouverEnLigne(message.de);
        const partie = duels.repondre(ws.compte, defieur.compte.id, message.accepte === true);
        if (!partie) return envoyer(defieur, { t: "defi_refuse", nom: ws.compte.nom });
        const base = { t: "petanque_debut", graine: partie.graine, mise: partie.mise };
        envoyer(defieur, { ...base, adversaire: ws.compte.nom, equipe: 0 });
        return envoyer(ws, { ...base, adversaire: defieur.compte.nom, equipe: 1 });
      }
      case "petanque_coup": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const coup = normaliserCoup(message);
        if (!coup) throw new ErreurJeu("format");
        const adversaire = duels.coup(ws.compte.id);
        return envoyerA(adversaire.id, { t: "petanque_coup", ...coup });
      }
      case "petanque_etat": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const boules = normaliserEtat(message.boules);
        if (!boules) throw new ErreurJeu("format");
        return envoyerA(duels.relais(ws.compte.id).id, { t: "petanque_etat", boules });
      }
      case "petanque_fin": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const verdict = duels.rapport(ws.compte.id, message.scores);
        if (verdict) return annoncerFin(verdict);
        const partie = duels.deJoueur.get(ws.compte.id);
        setTimeout(() => {
          if (!partie.terminee) annoncerFin(duels.verdict(partie));
        }, ATTENTE_RAPPORT_MS).unref();
        return;
      }
      case "petanque_quitter":
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        return quitterDuel(ws.compte);
      case "linkedin_envoi": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const m = linkedin.ajouter(ws.compte, message.texte);
        if (m === null) throw new ErreurJeu("format");
        if (m === "trop_rapide") throw new ErreurJeu("trop_rapide");
        for (const autre of sessions.values()) envoyer(autre, { t: "linkedin_message", message: m });
        return;
      }
      case "course_rejoindre": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        if (salle.rejoindre(ws.compte)) diffuserSalle();
        else envoyer(ws, { t: "course_salle", ...salle.description() });
        return;
      }
      case "course_quitter":
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        return quitterCourse(ws.compte);
      case "course_pos": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        if (!salle.estPilote(ws.compte.id)) return;
        const pos = normaliserPositionCourse(message);
        if (!pos) throw new ErreurJeu("format");
        positionsCourse.set(ws.compte.id, [ws.compte.nom, ...pos]);
        courseSale = true;
        return;
      }
      case "course_arrivee": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const a = salle.arrivee(ws.compte.id);
        envoyerAuxPilotes({ t: "course_arrivee_ok", ...a });
        return avancerCourse();
      }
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
        quitterDuel(ws.compte);
        quitterCourse(ws.compte);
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
    if (courseSale && salle.pilotes.length > 0) {
      courseSale = false;
      envoyerAuxPilotes({ t: "course_pos", j: [...positionsCourse.values()] });
    }
  }, DIFFUSION_MS);
  const courses = setInterval(avancerCourse, COURSE_MAJ_MS);

  return new Promise((resolve) => {
    serveurHttp.listen(config.port, () => {
      resolve({
        port: serveurHttp.address().port,
        sessions,
        async arreter() {
          clearInterval(battement);
          clearInterval(diffusion);
          clearInterval(courses);
          for (const ws of wss.clients) ws.terminate();
          await new Promise((fin) => wss.close(fin));
          await new Promise((fin) => serveurHttp.close(fin));
        },
      });
    });
  });
}
