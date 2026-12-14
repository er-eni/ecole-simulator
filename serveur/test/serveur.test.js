// Test de bout en bout : un vrai serveur WebSocket sur un port libre, de vrais clients.

import test from "node:test";
import assert from "node:assert/strict";
import { WebSocket } from "ws";
import { lireConfig, VERSION_JEU } from "../src/config.js";
import { StockageMemoire } from "../src/stockage_memoire.js";
import { Service } from "../src/service.js";
import { demarrerServeur } from "../src/serveur.js";

async function lancer(env = {}, course = {}) {
  const config = lireConfig({ PORT: "0", CODE_INVITATION: "sesame", MAX_COMPTES: "5", ...env });
  config.course = course;
  const service = new Service(new StockageMemoire(), config);
  const serveur = await demarrerServeur({ config, service, journal: { error() {} } });
  return { serveur, url: `ws://127.0.0.1:${serveur.port}` };
}

// Client de test : file d'attente des messages reçus. « suivant » ignore les messages de présence
// (parcelles, joueurs), l'état du monde à la connexion (historique LinkedIn, passants, records), « suivantType » les attend.
function client(url) {
  const ws = new WebSocket(url);
  const recus = [];
  const attentes = [];
  ws.on("message", (brut) => {
    const m = JSON.parse(brut.toString());
    const i = attentes.findIndex((a) => a.filtre(m));
    if (i >= 0) attentes.splice(i, 1)[0].resolve(m);
    else recus.push(m);
  });
  const ouvert = new Promise((resolve) => ws.on("open", resolve));
  const prendre = (filtre) =>
    new Promise((resolve) => {
      const i = recus.findIndex(filtre);
      if (i >= 0) resolve(recus.splice(i, 1)[0]);
      else attentes.push({ filtre, resolve });
    });
  const presence = (m) => ["parcelles", "joueurs", "linkedin_historique", "pnj_etat", "records", "pvp_protege", "maisons_etat", "etages_etat", "vehicules"].includes(m.t);
  return {
    ws,
    ouvert,
    // Les messages d'identification annoncent la version du jeu (sauf si le test en impose une).
    envoyer: (m) => ws.send(JSON.stringify(["inscription", "connexion", "reprise"].includes(m.t) && !("v" in m) ? { ...m, v: VERSION_JEU } : m)),
    suivant: () => prendre((m) => !presence(m)),
    suivantType: (type) => prendre((m) => m.t === type),
    ferme: new Promise((resolve) => ws.on("close", resolve)),
  };
}
test("inscription, sauvegarde, reconnexion par mot de passe puis par jeton", async () => {
  const { serveur, url } = await lancer();
  try {
    const a = client(url);
    await a.ouvert;
    a.envoyer({ t: "inscription", nom: "Marie", mdp: "motdepasse", code: "sesame" });
    const bienvenue = await a.suivant();
    assert.equal(bienvenue.t, "bienvenue");
    assert.equal(bienvenue.nom, "Marie");
    assert.equal(bienvenue.sauvegarde, null);
    assert.equal(bienvenue.inactivite_jours, 14);

    a.envoyer({ t: "sauvegarde", donnees: { version: 11, horodatage: 1, etat: { argent: 99 } } });
    assert.equal((await a.suivant()).t, "sauvegarde_ok");
    a.ws.close();

    const b = client(url);
    await b.ouvert;
    b.envoyer({ t: "connexion", nom: "marie", mdp: "motdepasse" });
    const b2 = await b.suivant();
    assert.equal(b2.sauvegarde.etat.argent, 99);

    const c = client(url);
    await c.ouvert;
    c.envoyer({ t: "reprise", jeton: b2.jeton });
    assert.equal((await c.suivant()).t, "bienvenue");
    // Le jeton n'a pas changé : b est toujours connecté, c aussi (reprise ne coupe pas, connexion oui).
    b.ws.close();
    c.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("erreurs : mauvais mot de passe, sauvegarde sans connexion, message invalide", async () => {
  const { serveur, url } = await lancer();
  try {
    const a = client(url);
    await a.ouvert;
    a.envoyer({ t: "connexion", nom: "Personne", mdp: "motdepasse" });
    const e1 = await a.suivant();
    assert.deepEqual([e1.t, e1.code], ["erreur", "identifiants"]);
    a.envoyer({ t: "sauvegarde", donnees: { version: 11, etat: {} } });
    assert.equal((await a.suivant()).code, "non_connecte");
    a.ws.send("pas du json");
    assert.equal((await a.suivant()).code, "format");
    a.envoyer({ t: "inconnu" });
    assert.equal((await a.suivant()).code, "format");
    a.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("une deuxième connexion au même compte déconnecte la première", async () => {
  const { serveur, url } = await lancer();
  try {
    const a = client(url);
    await a.ouvert;
    a.envoyer({ t: "inscription", nom: "Marie", mdp: "motdepasse", code: "sesame" });
    await a.suivant();
    const b = client(url);
    await b.ouvert;
    b.envoyer({ t: "connexion", nom: "Marie", mdp: "motdepasse" });
    assert.equal((await b.suivant()).t, "bienvenue");
    const coupure = await a.suivant();
    assert.deepEqual([coupure.t, coupure.raison], ["deconnecte", "autre_session"]);
    await a.ferme;
    b.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("la page de santé répond", async () => {
  const { serveur, url } = await lancer();
  try {
    const r = await fetch(url.replace("ws://", "http://") + "/sante");
    assert.equal(r.status, 200);
  } finally {
    await serveur.arreter();
  }
});


test("présence : parcelles annoncées, positions diffusées à tous, départ signalé", async () => {
  const { serveur, url } = await lancer();
  try {
    const a = client(url);
    await a.ouvert;
    a.envoyer({ t: "inscription", nom: "Alice", mdp: "motdepasse", code: "sesame" });
    assert.equal((await a.suivant()).parcelle, 0);
    const parcellesA = await a.suivantType("parcelles");
    assert.equal(parcellesA.liste.length, 1);
    assert.equal(parcellesA.liste[0].en_ligne, true);

    const b = client(url);
    await b.ouvert;
    b.envoyer({ t: "inscription", nom: "Bob", mdp: "motdepasse", code: "sesame" });
    assert.equal((await b.suivant()).parcelle, 1);
    const parcellesB = await b.suivantType("parcelles");
    assert.deepEqual(parcellesB.liste.map((l) => [l.p, l.nom]), [[0, "Alice"], [1, "Bob"]]);
    assert.equal((await a.suivantType("parcelles")).liste.length, 2, "Alice voit l'arrivée de Bob");

    // Bob se déplace : Alice reçoit sa position, arrondie, avec sa parcelle.
    b.envoyer({ t: "position", x: 101.234, y: 0.05, z: 12, r: 1.5, v: "" });
    const joueurs = await a.suivantType("joueurs");
    assert.deepEqual(joueurs.j[0].slice(0, 7), ["Bob", 1, 101.23, 0.1, 12, 1.5, ""]);
    assert.equal(joueurs.j[0][7] & 2, 2, "protégé à l'arrivée (drapeau 2)");

    // Une position hors du monde ou truquée est ignorée ; une voiture au nom bizarre est effacée.
    b.envoyer({ t: "position", x: 99999, y: 0, z: 0, r: 0 });
    b.envoyer({ t: "position", x: "abc", y: 0, z: 0, r: 0 });
    b.envoyer({ t: "position", x: 102, y: 0, z: 12, r: 0, v: "<b>" });
    const apres = await a.suivantType("joueurs");
    assert.deepEqual(apres.j[0].slice(0, 3), ["Bob", 1, 102]);
    assert.equal(apres.j[0][6], "");
    assert.equal(apres.j[0][8], "");

    // L'objet tenu en main est relayé aux autres ; un nom bizarre est effacé.
    b.envoyer({ t: "position", x: 103, y: 0, z: 12, r: 0, v: "", o: "canne" });
    assert.equal((await a.suivantType("joueurs")).j[0][8], "canne");
    b.envoyer({ t: "position", x: 104, y: 0, z: 12, r: 0, v: "", o: "<b>" });
    assert.equal((await a.suivantType("joueurs")).j[0][8], "");

    // Bob part : le panneau de sa parcelle passe « hors ligne ».
    b.ws.close();
    const depart = await a.suivantType("parcelles");
    assert.equal(depart.liste.find((l) => l.nom === "Bob").en_ligne, false);
    a.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("administrateur : liste, ordre livré en direct ou gardé, suppression qui déconnecte", async () => {
  const { serveur, url } = await lancer({ ADMIN_NOM: "Chef" });
  try {
    const chef = client(url);
    await chef.ouvert;
    chef.envoyer({ t: "inscription", nom: "Chef", mdp: "motdepasse", code: "sesame" });
    const bienvenueChef = await chef.suivant();
    assert.equal(bienvenueChef.admin, true);
    assert.deepEqual(bienvenueChef.ordres, []);

    const marie = client(url);
    await marie.ouvert;
    marie.envoyer({ t: "inscription", nom: "Marie", mdp: "motdepasse", code: "sesame" });
    assert.equal((await marie.suivant()).admin, false);

    // Un joueur ordinaire n'a aucun pouvoir.
    marie.envoyer({ t: "admin_joueurs" });
    assert.equal((await marie.suivant()).code, "interdit");
    marie.envoyer({ t: "admin_ordre", nom: "Chef", ordre: { type: "argent", montant: 5 } });
    assert.equal((await marie.suivant()).code, "interdit");
    marie.envoyer({ t: "admin_supprimer", nom: "Chef" });
    assert.equal((await marie.suivant()).code, "interdit");

    chef.envoyer({ t: "admin_joueurs" });
    const liste = (await chef.suivantType("admin_joueurs")).liste;
    assert.deepEqual(liste.map((l) => [l.nom, l.admin, l.en_ligne]), [["Chef", true, true], ["Marie", false, true]]);

    // Marie est en ligne : l'ordre lui arrive tout de suite.
    chef.envoyer({ t: "admin_ordre", nom: "Marie", ordre: { type: "argent", montant: 5000 } });
    const ok = await chef.suivantType("admin_ok");
    assert.deepEqual([ok.action, ok.nom, ok.livre], ["ordre", "Marie", true]);
    assert.deepEqual((await marie.suivantType("ordre")).ordre, { type: "argent", montant: 5000 });

    // Marie part : l'ordre suivant attend sa prochaine connexion.
    marie.ws.close();
    await marie.ferme;
    chef.envoyer({ t: "admin_ordre", nom: "Marie", ordre: { type: "ecole", ecole: "rennes" } });
    assert.equal((await chef.suivantType("admin_ok")).livre, false);
    const marie2 = client(url);
    await marie2.ouvert;
    marie2.envoyer({ t: "connexion", nom: "Marie", mdp: "motdepasse" });
    assert.deepEqual((await marie2.suivant()).ordres, [{ type: "ecole", ecole: "rennes" }]);

    // Suppression : Marie est déconnectée, sa parcelle disparaît de la liste.
    chef.envoyer({ t: "admin_supprimer", nom: "Marie" });
    assert.equal((await chef.suivantType("admin_ok")).action, "supprimer");
    const coupure = await marie2.suivantType("deconnecte");
    assert.equal(coupure.raison, "supprime");
    // Les anciennes listes (avec Marie) sont encore dans la file : on lit jusqu'à la dernière.
    let apres = [];
    for (let i = 0; i < 12; i++) {
      apres = (await chef.suivantType("parcelles")).liste;
      if (!apres.some((l) => l.nom === "Marie")) break;
    }
    assert.deepEqual(apres.map((l) => l.nom), ["Chef"]);
    chef.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("pétanque à deux : défi, coups relayés, état des boules, résultat validé", async () => {
  const { serveur, url } = await lancer();
  try {
    const alice = client(url);
    await alice.ouvert;
    alice.envoyer({ t: "inscription", nom: "Alice", mdp: "motdepasse", code: "sesame" });
    await alice.suivant();
    const bob = client(url);
    await bob.ouvert;
    bob.envoyer({ t: "inscription", nom: "Bob", mdp: "motdepasse", code: "sesame" });
    await bob.suivant();

    // Cas d'erreur : joueur absent, pas de partie en cours
    alice.envoyer({ t: "defi", nom: "Personne", mise: 0 });
    assert.equal((await alice.suivant()).code, "absent");
    alice.envoyer({ t: "petanque_coup", angle: 0, puissance: 0.5, tir: false });
    assert.equal((await alice.suivant()).code, "pas_de_partie");

    // Refus
    alice.envoyer({ t: "defi", nom: "bob", mise: 250 });
    assert.equal((await alice.suivant()).t, "defi_envoye");
    assert.deepEqual(await bob.suivant(), { t: "defi", de: "Alice", mise: 250 });
    bob.envoyer({ t: "defi_reponse", de: "Alice", accepte: false });
    assert.deepEqual(await alice.suivant(), { t: "defi_refuse", nom: "Bob" });

    // Acceptation
    alice.envoyer({ t: "defi", nom: "Bob", mise: 250 });
    await alice.suivant();
    await bob.suivant();
    bob.envoyer({ t: "defi_reponse", de: "Alice", accepte: true });
    const debutA = await alice.suivant();
    const debutB = await bob.suivant();
    assert.deepEqual([debutA.t, debutA.adversaire, debutA.equipe, debutA.mise], ["petanque_debut", "Bob", 0, 250]);
    assert.deepEqual([debutB.adversaire, debutB.equipe], ["Alice", 1]);
    assert.equal(debutA.graine, debutB.graine, "même graine pour les deux");

    // Un coup d'Alice arrive chez Bob, puis l'état des boules ; un coup truqué est refusé
    alice.envoyer({ t: "petanque_coup", angle: 0.1, puissance: 0.6, tir: true });
    assert.deepEqual(await bob.suivant(), { t: "petanque_coup", angle: 0.1, puissance: 0.6, tir: true });
    alice.envoyer({ t: "petanque_coup", angle: 99, puissance: 0.6, tir: true });
    assert.equal((await alice.suivant()).code, "format");
    alice.envoyer({ t: "petanque_etat", boules: [[-1, 0.5, 7, 0], [0, 0.4, 6.9, 0]] });
    assert.deepEqual((await bob.suivant()).boules, [[-1, 0.5, 7, 0], [0, 0.4, 6.9, 0]]);

    // Fin : les deux rapports concordent
    alice.envoyer({ t: "petanque_fin", scores: [7, 4] });
    bob.envoyer({ t: "petanque_fin", scores: [7, 4] });
    const finA = await alice.suivant();
    const finB = await bob.suivant();
    assert.deepEqual([finA.t, finA.gagnant, finA.mise, finA.litige], ["petanque_fin_ok", 0, 250, false]);
    assert.deepEqual(finB, finA);

    // Nouvelle partie : Bob s'en va en cours de route, Alice gagne
    bob.envoyer({ t: "defi", nom: "Alice", mise: 0 });
    await bob.suivant();
    await alice.suivant();
    alice.envoyer({ t: "defi_reponse", de: "Bob", accepte: true });
    await alice.suivant();
    await bob.suivant();
    bob.envoyer({ t: "petanque_coup", angle: 0, puissance: 0.5, tir: false });
    await alice.suivant();
    bob.ws.close();
    const abandon = await alice.suivant();
    assert.deepEqual([abandon.t, abandon.abandon, abandon.annule, abandon.gagnant], ["petanque_fin_ok", true, false, 1], "Bob (équipe 0) part : Alice (équipe 1) gagne");
    alice.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("course : salle d'attente, départ commun, positions, classement du serveur", async () => {
  const { serveur, url } = await lancer({}, { attenteMs: 300, delaiDepartMs: 200, tempsMinTourMs: 0, finMs: 800 });
  const pause = (ms) => new Promise((r) => setTimeout(r, ms));
  try {
    const alice = client(url);
    await alice.ouvert;
    alice.envoyer({ t: "inscription", nom: "Alice", mdp: "motdepasse", code: "sesame" });
    await alice.suivant();
    const bob = client(url);
    await bob.ouvert;
    bob.envoyer({ t: "inscription", nom: "Bob", mdp: "motdepasse", code: "sesame" });
    await bob.suivant();

    // Hors de la salle : positions ignorées, pas d'arrivée possible
    alice.envoyer({ t: "course_arrivee" });
    assert.equal((await alice.suivant()).code, "pas_de_course");

    alice.envoyer({ t: "course_rejoindre" });
    assert.deepEqual(await alice.suivant(), { t: "course_salle", noms: ["Alice"], depart_dans: -1 });
    bob.envoyer({ t: "course_rejoindre" });
    const salleB = await bob.suivant();
    assert.deepEqual(salleB.noms, ["Alice", "Bob"]);
    assert.ok(salleB.depart_dans >= 0 && salleB.depart_dans <= 300);

    // Le départ est donné aux deux, avec la grille dans l'ordre d'arrivée
    const departA = await alice.suivant();
    const departA2 = departA.t === "course_depart" ? departA : await alice.suivantType("course_depart");
    assert.deepEqual([departA2.tours, departA2.noms, departA2.dans], [3, ["Alice", "Bob"], 200]);
    assert.equal((await bob.suivantType("course_depart")).noms[1], "Bob");

    // Positions : Bob voit celle d'Alice (coordonnées du circuit)
    alice.envoyer({ t: "course_pos", x: 3.456, z: -7, r: 1.2, v: "kart" });
    let vue = [];
    for (let i = 0; i < 10 && !vue.some((j) => j[0] === "Alice"); i++) vue = (await bob.suivantType("course_pos")).j;
    assert.deepEqual(vue.find((j) => j[0] === "Alice"), ["Alice", 3.46, -7, 1.2, "kart"]);
    alice.envoyer({ t: "course_pos", x: 500, z: 0, r: 0 });
    assert.equal((await alice.suivantType("erreur")).code, "format");

    // Arrivées : Bob d'abord, Alice ensuite ; le serveur annonce le classement
    await pause(300);
    bob.envoyer({ t: "course_arrivee" });
    const okA = await alice.suivantType("course_arrivee_ok");
    assert.deepEqual([okA.nom, okA.rang], ["Bob", 1]);
    await pause(50);
    alice.envoyer({ t: "course_arrivee" });
    const fin = await bob.suivantType("course_fin");
    assert.deepEqual(fin.classement.map((c) => [c.nom, c.rang]), [["Bob", 1], ["Alice", 2]]);
    assert.ok(fin.classement[0].temps <= fin.classement[1].temps);

    // La salle est libre : on peut la rejoindre de nouveau
    alice.envoyer({ t: "course_rejoindre" });
    assert.deepEqual((await alice.suivantType("course_salle")).noms, ["Alice"]);
    alice.envoyer({ t: "course_quitter" });
    alice.ws.close();
    bob.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("version : un client d'une autre version est déconnecté, la bonne version passe", async () => {
  const { serveur, url } = await lancer();
  try {
    for (const v of [undefined, "0.0.1", 19]) {
      const vieux = client(url);
      await vieux.ouvert;
      vieux.envoyer({ t: "inscription", nom: "Ancien", mdp: "motdepasse", code: "sesame", v });
      assert.deepEqual(await vieux.suivant(), { t: "deconnecte", raison: "version" });
      await vieux.ferme;
    }
    const neuf = client(url);
    await neuf.ouvert;
    neuf.envoyer({ t: "inscription", nom: "Ancien", mdp: "motdepasse", code: "sesame" });
    assert.equal((await neuf.suivant()).t, "bienvenue", "le compte n'a pas été créé par les essais refusés");
    // Reprise avec une autre version : refusée aussi
    const intrus = client(url);
    await intrus.ouvert;
    intrus.envoyer({ t: "reprise", jeton: "x", v: "0.1.0" });
    assert.equal((await intrus.suivant()).raison, "version");
    neuf.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("LinkedIn : un message est relayé à tous, l'historique est donné à la connexion", async () => {
  const { serveur, url } = await lancer();
  try {
    const a = client(url);
    await a.ouvert;
    a.envoyer({ t: "inscription", nom: "Alice", mdp: "motdepasse", code: "sesame" });
    assert.equal((await a.suivant()).t, "bienvenue");
    assert.deepEqual((await a.suivantType("linkedin_historique")).messages, []);
    const b = client(url);
    await b.ouvert;
    b.envoyer({ t: "inscription", nom: "Bob", mdp: "motdepasse", code: "sesame" });
    assert.equal((await b.suivant()).t, "bienvenue");
    await b.suivantType("linkedin_historique");

    a.envoyer({ t: "linkedin_envoi", texte: "  Fier   d'annoncer\nque je suis fier.  " });
    const chezB = (await b.suivantType("linkedin_message")).message;
    const chezA = (await a.suivantType("linkedin_message")).message;
    assert.equal(chezB.nom, "Alice");
    assert.equal(chezB.texte, "Fier d'annoncer que je suis fier.");
    assert.deepEqual(chezA, chezB);

    // Trop vite : refusé (l'intervalle minimal du serveur)
    a.envoyer({ t: "linkedin_envoi", texte: "encore" });
    assert.equal((await a.suivantType("erreur")).code, "trop_rapide");
    // Texte vide : refusé
    b.envoyer({ t: "linkedin_envoi", texte: "   " });
    assert.equal((await b.suivantType("erreur")).code, "format");
    // Texte trop long : coupé
    b.envoyer({ t: "linkedin_envoi", texte: "x".repeat(900) });
    assert.equal((await a.suivantType("linkedin_message")).message.texte.length, 200);

    // Un nouvel arrivant reçoit l'historique (deux messages, du plus ancien au plus récent)
    const c = client(url);
    await c.ouvert;
    c.envoyer({ t: "inscription", nom: "Chloe", mdp: "motdepasse", code: "sesame" });
    await c.suivant();
    const histo = (await c.suivantType("linkedin_historique")).messages;
    assert.deepEqual(histo.map((m) => m.nom), ["Alice", "Bob"]);
    for (const x of [a, b, c]) x.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("LinkedIn : il faut être connecté pour écrire", async () => {
  const { serveur, url } = await lancer();
  try {
    const a = client(url);
    await a.ouvert;
    a.envoyer({ t: "linkedin_envoi", texte: "coucou" });
    assert.equal((await a.suivantType("erreur")).code, "non_connecte");
    a.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("véhicules garés : vus par les autres, aussi par un nouvel arrivant, retirés au départ", async () => {
  const { serveur, url } = await lancer();
  try {
    const a = client(url);
    await a.ouvert;
    a.envoyer({ t: "inscription", nom: "Alice", mdp: "motdepasse", code: "sesame" });
    await a.suivant();
    a.envoyer({ t: "vehicules", l: [["air_ulm", 400, 0.1, 5, 1]] });
    assert.deepEqual((await a.suivantType("vehicules")).j, [["Alice", [["air_ulm", 400, 0.1, 5, 1]]]]);
    const b = client(url);
    await b.ouvert;
    b.envoyer({ t: "inscription", nom: "Bob", mdp: "motdepasse", code: "sesame" });
    assert.deepEqual((await b.suivantType("vehicules")).j, [["Alice", [["air_ulm", 400, 0.1, 5, 1]]]]);
    a.ws.close();
    assert.deepEqual((await b.suivantType("vehicules")).j, []);
    b.ws.close();
  } finally {
    await serveur.arreter();
  }
});
