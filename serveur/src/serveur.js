// Couche réseau : serveur HTTP (page de santé) et WebSocket (le protocole du jeu, en JSON).
//
// Client -> serveur :
//   {t:"inscription", nom, mdp, code}   {t:"connexion", nom, mdp}   {t:"reprise", jeton}
//   {t:"sauvegarde", donnees}           {t:"ping"}
//   {t:"position", x, y, z, r, v}       (position dans le monde, voir presence.js)
//   {t:"vehicules", l:[[v,x,y,z,r]]}    (mes véhicules à l'arrêt ; rediffusés à tous : {t:"vehicules", j:[[nom, l]]})
//   {t:"defi", nom, mise}   {t:"defi_reponse", de, accepte}   défi de pétanque à un joueur en ligne
//   {t:"petanque_coup", angle, puissance, tir}   {t:"petanque_etat", boules:[[équipe,x,y,morte]]}
//   {t:"petanque_fin", scores:[défieur, défié]}   {t:"petanque_quitter"}
//   {t:"linkedin_envoi", texte}   un message dans le fil LinkedIn (voir linkedin.js)
//   {t:"pnj_ecrase", id}   un passant (n° 0 à 39, partagés par tous) a été renversé (voir pnj.js)
//   {t:"pvp_touche", cible, mode:"voiture"|"balle"}   j'ai écrasé / touché ce joueur (voir pvp.js)
//   {t:"sms", a, texte}   un message à un joueur en ligne (voir telephone.js)
//   {t:"contrat", cible, type}   blocus | tueur | pizza | controleur | paparazzi | depanneur ; {t:"contrat_fin", type}   (blocus levé…)
//   {t:"record_envoi", circuit, temps}   mon meilleur tour sur « piste » ou « grand » (secondes)
//   {t:"course_rejoindre", circuit}   {t:"course_quitter"}   {t:"course_pos", x, z, r, v}   {t:"course_arrivee"}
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
//   {t:"pnj_etat", heure, morts:[[id, ts]]}   à la connexion (heure du serveur en ms, passants à terre)   {t:"pnj_mort", id, ts, par}   à tous
//   {t:"pvp_assomme", par, mode, duree_ms, protege_ms}   à la victime : assommée pour duree_ms, protégée pour protege_ms (réveil compris)
//   {t:"sms", de, texte}   {t:"contrat", type, de, duree_ms}   à la cible, dont le jeu joue la scène
//   {t:"tel_ok", genre, a, type}   {t:"tel_refus", genre, type, raison}   raison : absent | trop_rapide | cible_occupee | deja | protege | format
//   {t:"pvp_protege", duree_ms}   à l'arrivée dans le monde : 10 s d'invincibilité (elle s'arrête si on attaque)
//   {t:"joueurs", j:[[nom, parcelle, x, y, z, r, v, drapeaux]]}   drapeaux : 1 = assommé, 2 = protégé
//   {t:"maisons_etat", liste:[{p, nom, maison, cible, fin}]}   à la connexion puis à chaque changement : parcelles de maison achetées (fin du chantier en ms)
//   {t:"maison_ok", action:"parcelle"|"construire", p | maison, ancienne, fin}   à l'acheteur : le jeu débite alors le prix
//   {t:"records", circuit, liste:[{nom, temps}]}   les 4 meilleurs tours (à la connexion, puis à chaque amélioration)
//   {t:"ordre", ordre}   ordre de l'administrateur à appliquer tout de suite (les absents le reçoivent dans « ordres »)
//   {t:"admin_joueurs", liste:[{nom, parcelle, ecole, admin, cree, activite, en_ligne}]}   {t:"admin_ok", action, nom, livre}
//   {t:"erreur", code}   {t:"deconnecte", raison}   {t:"pong", heure}
//   Les messages inscription, connexion et reprise portent v : la version du jeu. Une autre version que celle du serveur
//   reçoit {t:"deconnecte", raison:"version"} puis la connexion est fermée (le jeu propose de recharger la page).
//   {t:"visite", p}   -> {t:"visite_ecole", p, nom, ecole, theme, etat}   (visiter l'école d'une parcelle occupée)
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
import { PnjMonde } from "./pnj.js";
import { Pvp, RAYON_LIBRE_M } from "./pvp.js";
import { Telephone } from "./telephone.js";
import { Maisons } from "./maisons.js";
import { Tour } from "./tour.js";
import { Chocs } from "./chocs.js";
import { Etages } from "./etages.js";
import { CIRCUITS, RECORDS_AFFICHES, circuitValide, tempsCredible } from "./circuits.js";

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
  const pnj = new PnjMonde();
  const tour = new Tour();
  const chocs = new Chocs();
  const pvp = new Pvp(config.pvpProtectionMs);
  const telephone = new Telephone();
  const maisons = new Maisons(service.stockage);
  const etages = new Etages(service.stockage);
  const dernierPnj = new Map(); // id du compte -> date de son dernier passant renversé
  const dernierRecord = new Map(); // id du compte -> date de son dernier record envoyé
  // Une salle de course par circuit : { salle, positions (id du pilote -> [nom, x, z, cap, voiture]), sale }.
  const salles = new Map();
  for (const [id, def] of Object.entries(CIRCUITS)) {
    if (def.aerien) continue; // la course aérienne n'a qu'un classement, pas de salle de départ commun
    salles.set(id, { id, salle: new Salle(undefined, { tempsMinTourMs: def.tempsMinTourMs, ...config.course }), positions: new Map(), sale: false });
  }
  const circuitDe = new Map(); // id du compte -> circuit de la salle où il est inscrit
  const salleDe = (compte) => salles.get(circuitDe.get(compte.id)) ?? null;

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

  // Comme trouverEnLigne, mais renvoie null si le joueur est hors ligne (un nom invalide reste une erreur de format).
  function trouverOuNull(nom) {
    try {
      return trouverEnLigne(nom);
    } catch (e) {
      if (e instanceof ErreurJeu && e.code === "absent") return null;
      throw e;
    }
  }

  function envoyerAuxPilotes(s, message, pilotes = s.salle.pilotes) {
    for (const p of pilotes) envoyerA(p.id, message);
  }

  function diffuserSalle(s) {
    envoyerAuxPilotes(s, { t: "course_salle", ...s.salle.description() });
  }

  // Un pilote quitte la course (volontairement ou coupé).
  function quitterCourse(compte) {
    const s = salleDe(compte);
    if (!s) return;
    circuitDe.delete(compte.id);
    s.positions.delete(compte.id);
    if (s.salle.quitter(compte.id)) {
      s.sale = true;
      if (s.salle.etat === "attente") diffuserSalle(s);
    }
  }

  // Fait avancer les salles (départ, fin) et prévient les pilotes.
  function avancerCourse() {
    for (const s of salles.values()) {
      for (const ev of s.salle.maj()) {
        if (ev.type === "depart") {
          envoyerAuxPilotes(s, { t: "course_depart", tours: TOURS, noms: ev.noms, dans: ev.dans }, ev.pilotes);
          journal.info?.(`[course ${s.id}] départ : ${ev.noms.join(", ")}`);
        } else if (ev.type === "fin") {
          envoyerAuxPilotes(s, { t: "course_fin", classement: ev.classement }, ev.pilotes);
          for (const p of ev.pilotes) {
            s.positions.delete(p.id);
            circuitDe.delete(p.id);
          }
          journal.info?.(`[course ${s.id}] fin : ${ev.classement.map((c) => `${c.rang || "-"}.${c.nom}`).join(" ")}`);
        }
      }
    }
  }

  // Les 4 meilleurs tours de chaque circuit, envoyés à un joueur qui arrive.
  async function envoyerEtages(ws) {
    try {
      envoyer(ws, { t: "etages_etat", liste: await etages.etat() });
    } catch (erreur) {
      journal.error("Envoi des étages impossible :", erreur);
    }
  }

  async function diffuserEtages() {
    try {
      diffuser({ t: "etages_etat", liste: await etages.etat() });
    } catch (erreur) {
      journal.error("Diffusion des étages impossible :", erreur);
    }
  }

  async function envoyerMaisons(ws) {
    try {
      envoyer(ws, { t: "maisons_etat", liste: await maisons.etat() });
    } catch (erreur) {
      journal.error("Envoi des maisons impossible :", erreur);
    }
  }

  async function diffuserMaisons() {
    try {
      diffuser({ t: "maisons_etat", liste: await maisons.etat() });
    } catch (erreur) {
      journal.error("Diffusion des maisons impossible :", erreur);
    }
  }

  async function envoyerRecords(ws) {
    try {
      for (const circuit of Object.keys(CIRCUITS)) {
        envoyer(ws, { t: "records", circuit, liste: await service.stockage.meilleursTemps(circuit, RECORDS_AFFICHES) });
      }
    } catch (erreur) {
      journal.error("Envoi des records impossible :", erreur);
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
    pvp.oublier(idCompte);
    telephone.oublier(idCompte);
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
    envoyer(ws, { t: "pnj_etat", heure: Date.now(), morts: pnj.etat() });
    // Protection de l'arrivée (pas à chaque reprise de connexion : on ne s'en sert pas pour fuir un combat).
    const maintenantSession = Date.now();
    if (pvp.arrivee(compte.id, maintenantSession) && pvp.protectionMs > 0) {
      envoyer(ws, { t: "pvp_protege", duree_ms: Math.max(pvp.finProtege.get(compte.id) - maintenantSession, 0) });
    }
    envoyerRecords(ws);
    envoyerMaisons(ws);
    envoyerEtages(ws);
    const chute = tour.etat(Date.now());
    if (chute) envoyer(ws, chute);
    if (presence.vehicules.size > 0) envoyer(ws, presence.instantaneVehiculesSansRaz());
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
        return envoyer(ws, { t: "pong", heure: Date.now() });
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
        const lacAvant = !!ws.compte.lac;
        const maj = await service.sauvegarder(ws.compte, message.donnees);
        if (ws.compte.ecole !== ecoleAvant || !!ws.compte.lac !== lacAvant) diffuserParcelles();
        return envoyer(ws, { t: "sauvegarde_ok", maj });
      }
      case "visite": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const v = await service.visiteEcole(message.p);
        return envoyer(ws, { t: "visite_ecole", ...v });
      }
      case "position":
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        presence.placer(ws.compte, message);
        return;
      case "vehicules":
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        presence.garer(ws.compte, message);
        return;
      case "choc": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const maintenant = Date.now();
        let cible = null;
        if (message.n) {
          try {
            cible = trouverEnLigne(message.n).compte;
          } catch {
            return; // parti entre-temps : ses véhicules aussi
          }
          // Un joueur protégé (arrivée, réveil) ne peut ni percuter ni être percuté.
          if (pvp.protege(ws.compte.id, maintenant) || pvp.protege(cible.id, maintenant)) return;
        }
        if (!chocs.signaler(presence, ws.compte.id, cible?.id ?? null, message, maintenant)) return;
        const boum = { t: "explosion", x: message.x, y: message.y, z: message.z, de: ws.compte.nom, a: cible?.nom ?? "", v: message.v };
        for (const autre of sessions.values()) envoyer(autre, boum);
        return;
      }
      case "tour_crash": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const maintenant = Date.now();
        if (tour.percuter(message, maintenant)) for (const autre of sessions.values()) envoyer(autre, tour.etat(maintenant));
        return;
      }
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
      case "pnj_ecrase": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const maintenant = Date.now();
        if (maintenant - (dernierPnj.get(ws.compte.id) ?? 0) < 150) throw new ErreurJeu("trop_rapide");
        dernierPnj.set(ws.compte.id, maintenant);
        if (!pnj.valide(message.id)) throw new ErreurJeu("format");
        if (pnj.renverser(message.id, maintenant)) diffuser({ t: "pnj_mort", id: message.id, ts: maintenant, par: ws.compte.nom });
        return;
      }
      case "pvp_touche": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const cible = trouverEnLigne(message.cible);
        const a = presence.joueurs.get(ws.compte.id);
        const c = presence.joueurs.get(cible.compte.id);
        const r = pvp.toucher({
          attaquant: ws.compte.id, cible: cible.compte.id, mode: message.mode,
          posA: a && { x: a.x, z: a.z }, posC: c && { x: c.x, z: c.z },
        });
        if (!r.ok) {
          if (r.raison === "format") throw new ErreurJeu("format");
          return; // coup refusé (trop loin, école, déjà assommé…) : sans effet, sans erreur
        }
        envoyer(cible, { t: "pvp_assomme", par: ws.compte.nom, mode: message.mode, duree_ms: r.finMs - Date.now(), protege_ms: r.protegeMs });
        presence.sale = true;
        journal.info?.(`[pvp] ${ws.compte.nom} -> ${cible.compte.nom} (${message.mode})`);
        return;
      }
      case "sms": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const cible = trouverOuNull(message.a);
        if (!cible) return envoyer(ws, { t: "tel_refus", genre: "sms", raison: "absent" });
        const r = telephone.sms({ de: ws.compte.id, a: cible.compte.id, texte: message.texte });
        if (!r.ok) return envoyer(ws, { t: "tel_refus", genre: "sms", raison: r.raison });
        envoyer(cible, { t: "sms", de: ws.compte.nom, texte: r.texte });
        return envoyer(ws, { t: "tel_ok", genre: "sms", a: cible.compte.nom });
      }
      case "contrat": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const cible = trouverOuNull(message.cible);
        if (!cible) return envoyer(ws, { t: "tel_refus", genre: "contrat", type: message.type, raison: "absent" });
        const c = presence.joueurs.get(cible.compte.id);
        const maintenant = Date.now();
        const r = telephone.contrat({
          de: ws.compte.id, cible: cible.compte.id, type: message.type, maintenant,
          etat: { enEcole: !!c && Math.hypot(c.x, c.z) > RAYON_LIBRE_M, protege: pvp.protege(cible.compte.id, maintenant) },
        });
        if (!r.ok) return envoyer(ws, { t: "tel_refus", genre: "contrat", type: message.type, raison: r.raison });
        envoyer(cible, { t: "contrat", type: message.type, de: ws.compte.nom, duree_ms: r.dureeMs });
        journal.info?.(`[contrat] ${ws.compte.nom} -> ${cible.compte.nom} (${message.type})`);
        return envoyer(ws, { t: "tel_ok", genre: "contrat", type: message.type, a: cible.compte.nom });
      }
      case "contrat_fin": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        telephone.terminer(ws.compte.id, message.type);
        return;
      }
      case "etage_acheter": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const r = await etages.acheter(ws.compte, message.e, message.prix);
        if (!r.ok) {
          if (r.raison === "prix") await envoyerEtages(ws);   // qu'il voie le prix à jour
          throw new ErreurJeu(r.raison === "format" ? "format" : `etage_${r.raison}`);
        }
        envoyer(ws, { t: "etage_ok", e: r.e, prix: r.prix });
        journal.info?.(`[tour] ${ws.compte.nom} achète l'étage ${r.e + 1} pour ${r.prix}${r.ancien ? ` (à ${r.ancien})` : ""}`);
        await diffuserEtages();
        return;
      }
      case "maison_parcelle": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const r = await maisons.acheterParcelle(ws.compte, message.p);
        if (!r.ok) throw new ErreurJeu(r.raison === "format" ? "format" : `maison_${r.raison}`);
        envoyer(ws, { t: "maison_ok", action: "parcelle", p: r.p });
        journal.info?.(`[maison] ${ws.compte.nom} achète la parcelle ${r.p}`);
        await diffuserMaisons();
        return;
      }
      case "maison_construire": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const r = await maisons.construire(ws.compte, message.maison);
        if (!r.ok) throw new ErreurJeu(r.raison === "format" ? "format" : `maison_${r.raison}`);
        envoyer(ws, { t: "maison_ok", action: "construire", maison: r.maison, ancienne: r.ancienne, fin: r.fin });
        journal.info?.(`[maison] ${ws.compte.nom} construit « ${r.maison} »`);
        await diffuserMaisons();
        return;
      }
      case "record_envoi": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        if (!circuitValide(message.circuit)) throw new ErreurJeu("format");
        const maintenant = Date.now();
        if (maintenant - (dernierRecord.get(ws.compte.id) ?? 0) < 1000) throw new ErreurJeu("trop_rapide");
        dernierRecord.set(ws.compte.id, maintenant);
        if (!tempsCredible(message.circuit, message.temps)) throw new ErreurJeu("trop_tot");
        const temps = Math.round(message.temps * 100) / 100;
        if (await service.stockage.ameliorerRecord(message.circuit, ws.compte.id, ws.compte.nom, temps)) {
          diffuser({ t: "records", circuit: message.circuit, liste: await service.stockage.meilleursTemps(message.circuit, RECORDS_AFFICHES) });
        }
        return;
      }
      case "course_rejoindre": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const circuit = message.circuit === undefined ? "piste" : message.circuit;
        if (!circuitValide(circuit) || CIRCUITS[circuit].aerien) throw new ErreurJeu("format");
        if (circuitDe.has(ws.compte.id) && circuitDe.get(ws.compte.id) !== circuit) quitterCourse(ws.compte);
        const s = salles.get(circuit);
        if (s.salle.rejoindre(ws.compte)) {
          circuitDe.set(ws.compte.id, circuit);
          diffuserSalle(s);
        } else {
          envoyer(ws, { t: "course_salle", ...s.salle.description() });
        }
        return;
      }
      case "course_quitter":
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        return quitterCourse(ws.compte);
      case "course_pos": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const s = salleDe(ws.compte);
        if (!s || !s.salle.estPilote(ws.compte.id)) return;
        const pos = normaliserPositionCourse(message);
        if (!pos) throw new ErreurJeu("format");
        s.positions.set(ws.compte.id, [ws.compte.nom, ...pos]);
        s.sale = true;
        return;
      }
      case "course_arrivee": {
        if (!ws.compte) throw new ErreurJeu("non_connecte");
        const s = salleDe(ws.compte);
        if (!s) throw new ErreurJeu("pas_de_course");
        const a = s.salle.arrivee(ws.compte.id);
        envoyerAuxPilotes(s, { t: "course_arrivee_ok", ...a });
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
        diffuserMaisons();   // sa parcelle de maison est de nouveau à vendre
        diffuserEtages();    // et ses étages aussi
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
        pvp.oublier(ws.compte.id);
        telephone.oublier(ws.compte.id);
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

  let derniereSignature = "";
  // Positions des joueurs : envoyées à tous, seulement quand quelque chose a changé.
  const diffusion = setInterval(() => {
    // Les drapeaux (assommé, protégé) changent avec le temps : on rediffuse quand ils changent.
    const maintenant = Date.now();
    const drapeaux = (id) => (pvp.assomme(id, maintenant) ? 1 : 0) | (pvp.protege(id, maintenant) ? 2 : 0);
    const signature = [...presence.joueurs.keys()].map((id) => `${id}:${drapeaux(id)}`).join(",");
    if (signature !== derniereSignature) {
      derniereSignature = signature;
      presence.sale = true;
    }
    if (presence.sale) diffuser(presence.instantane(drapeaux));
    if (presence.vehiculesSales) diffuser(presence.instantaneVehicules());
    for (const s of salles.values()) {
      if (s.sale && s.salle.pilotes.length > 0) {
        s.sale = false;
        envoyerAuxPilotes(s, { t: "course_pos", j: [...s.positions.values()] });
      }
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
