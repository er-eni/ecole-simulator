// Test de bout en bout : un vrai serveur WebSocket sur un port libre, de vrais clients.

import test from "node:test";
import assert from "node:assert/strict";
import { WebSocket } from "ws";
import { lireConfig } from "../src/config.js";
import { StockageMemoire } from "../src/stockage_memoire.js";
import { Service } from "../src/service.js";
import { demarrerServeur } from "../src/serveur.js";

async function lancer() {
  const config = lireConfig({ PORT: "0", CODE_INVITATION: "sesame", MAX_COMPTES: "5" });
  const service = new Service(new StockageMemoire(), config);
  const serveur = await demarrerServeur({ config, service, journal: { error() {} } });
  return { serveur, url: `ws://127.0.0.1:${serveur.port}` };
}

// Client de test : file d'attente des messages reçus.
function client(url) {
  const ws = new WebSocket(url);
  const recus = [];
  const attentes = [];
  ws.on("message", (brut) => {
    const m = JSON.parse(brut.toString());
    const a = attentes.shift();
    if (a) a(m);
    else recus.push(m);
  });
  const ouvert = new Promise((resolve) => ws.on("open", resolve));
  return {
    ws,
    ouvert,
    envoyer: (m) => ws.send(JSON.stringify(m)),
    suivant: () => new Promise((resolve) => (recus.length ? resolve(recus.shift()) : attentes.push(resolve))),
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
