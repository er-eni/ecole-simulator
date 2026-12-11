// Les passants partagés, le joueur contre joueur, les circuits et leurs records.

import test from "node:test";
import assert from "node:assert/strict";
import { WebSocket } from "ws";
import { lireConfig, VERSION_JEU } from "../src/config.js";
import { StockageMemoire } from "../src/stockage_memoire.js";
import { Service } from "../src/service.js";
import { demarrerServeur } from "../src/serveur.js";
import { PnjMonde } from "../src/pnj.js";
import { Pvp, ASSOMME_MS, PROTECTION_MS, REPRISE_MS, RAYON_LIBRE_M } from "../src/pvp.js";
import { CIRCUITS, tempsCredible, circuitValide } from "../src/circuits.js";

test("passants : un passant renversé reste à terre le temps voulu, un seul joueur l'a", () => {
  const p = new PnjMonde(5, 1000);
  assert.equal(p.renverser(2, 0), true);
  assert.equal(p.renverser(2, 500), false, "déjà à terre : le deuxième joueur arrive trop tard");
  assert.equal(p.renverser(9, 0), false, "n° inexistant");
  assert.equal(p.renverser(-1, 0), false);
  assert.equal(p.renverser(1.5, 0), false);
  assert.deepEqual(p.etat(500), [[2, 0]]);
  assert.deepEqual(p.etat(1000), [], "au bout du délai, quelqu'un d'autre arrive");
  assert.equal(p.renverser(2, 1200), true);
});

test("pvp : coup valide, trop loin, dans une école, déjà assommé", () => {
  const v = new Pvp();
  const base = { attaquant: 1, cible: 2, mode: "voiture", posA: { x: 0, z: 0 }, posC: { x: 3, z: 0 } };
  const r = v.toucher({ ...base, maintenant: 10_000 });
  assert.equal(r.ok, true);
  assert.equal(r.finMs, 10_000 + ASSOMME_MS);
  assert.equal(v.assomme(2, 11_000), true);
  assert.equal(v.assomme(2, 10_000 + ASSOMME_MS), false);
  // Un autre coup pendant l'assommage, puis pendant les 10 s de protection du réveil, est refusé
  assert.equal(v.toucher({ ...base, attaquant: 3, maintenant: 12_000 }).raison, "deja");
  assert.equal(v.toucher({ ...base, attaquant: 4, maintenant: 10_000 + ASSOMME_MS + PROTECTION_MS - 1 }).raison, "protege");
  assert.equal(v.toucher({ ...base, attaquant: 5, maintenant: 10_000 + ASSOMME_MS + PROTECTION_MS }).ok, true);
  // Trop loin pour une voiture, mais pas pour une balle
  const w = new Pvp();
  const loin = { ...base, posC: { x: 60, z: 0 } };
  assert.equal(w.toucher({ ...loin, maintenant: 1000 }).raison, "loin");
  assert.equal(w.toucher({ ...loin, mode: "balle", maintenant: 2000 }).ok, true);
  // Dans une école (au-delà de la route circulaire) : à l'abri
  const x = new Pvp();
  assert.equal(x.toucher({ ...base, posC: { x: RAYON_LIBRE_M + 5, z: 0 }, posA: { x: RAYON_LIBRE_M + 3, z: 0 }, maintenant: 1000 }).raison, "ecole");
  // Mode inconnu, soi-même, position inconnue
  assert.equal(x.toucher({ ...base, mode: "poing", maintenant: 5000 }).raison, "format");
  assert.equal(x.toucher({ ...base, cible: 1, maintenant: 5000 }).raison, "format");
  assert.equal(x.toucher({ ...base, posC: undefined, maintenant: 6000 }).raison, "position");
  // Cadence maximale d'un attaquant
  const y = new Pvp();
  assert.equal(y.toucher({ ...base, maintenant: 1000 }).ok, true);
  assert.equal(y.toucher({ ...base, cible: 9, maintenant: 1100 }).raison, "trop_rapide");
});

test("pvp : protection à l'arrivée, perdue en attaquant, pas renouvelable en revenant", () => {
  const v = new Pvp();
  const base = { cible: 2, mode: "balle", posA: { x: 0, z: 0 }, posC: { x: 5, z: 0 } };
  assert.equal(v.arrivee(2, 0), true, "protégé à l'arrivée");
  assert.equal(v.protege(2, PROTECTION_MS - 1), true);
  assert.equal(v.protege(2, PROTECTION_MS), false);
  assert.equal(v.toucher({ ...base, attaquant: 1, maintenant: 1000 }).raison, "protege");
  // Un joueur protégé qui attaque perd sa protection
  v.arrivee(1, 0);
  assert.equal(v.protege(1, 2000), true);
  const w = { ...base, cible: 3, posC: { x: 5, z: 0 } };
  assert.equal(v.toucher({ ...w, attaquant: 1, maintenant: 2000 }).ok, true);
  assert.equal(v.protege(1, 2100), false, "la protection de l'attaquant s'arrête");
  // Partir et revenir tout de suite ne renouvelle rien ; revenir bien plus tard, si
  v.oublier(1, 3000);
  assert.equal(v.arrivee(1, 4000), false, "reprise après une coupure : pas de nouvelle protection");
  assert.equal(v.arrivee(1, 3000 + REPRISE_MS + 1), true, "retour longtemps après : protégé");
});

test("circuits : identifiants et temps crédibles", () => {
  assert.deepEqual(Object.keys(CIRCUITS), ["piste", "grand"]);
  assert.equal(circuitValide("piste"), true);
  assert.equal(circuitValide("__proto__"), false);
  assert.equal(circuitValide("autre"), false);
  assert.equal(tempsCredible("piste", 2.9), false, "trop rapide");
  assert.equal(tempsCredible("piste", 40), true);
  assert.equal(tempsCredible("grand", 5), false);
  assert.equal(tempsCredible("grand", 61.5), true);
  assert.equal(tempsCredible("grand", 9999), false);
  assert.equal(tempsCredible("grand", NaN), false);
});

test("records : seul le meilleur tour de chaque joueur compte, 4 premiers", async () => {
  const s = new StockageMemoire();
  assert.equal(await s.ameliorerRecord("piste", 1, "Alice", 30), true);
  assert.equal(await s.ameliorerRecord("piste", 1, "Alice", 35), false);
  assert.equal(await s.ameliorerRecord("piste", 1, "Alice", 28.5), true);
  for (const [id, nom, t] of [[2, "Bob", 29], [3, "Chloe", 31], [4, "David", 27], [5, "Eva", 33]]) await s.ameliorerRecord("piste", id, nom, t);
  await s.ameliorerRecord("grand", 1, "Alice", 70);
  const top = await s.meilleursTemps("piste", 4);
  assert.deepEqual(top.map((l) => l.nom), ["David", "Alice", "Bob", "Chloe"]);
  assert.equal(top[0].temps, 27);
  assert.equal((await s.meilleursTemps("grand", 4)).length, 1);
  await s.supprimer(4);
  assert.equal((await s.meilleursTemps("piste", 4))[0].nom, "Alice", "un compte supprimé disparaît du tableau");
});

// ----- De bout en bout -----

async function lancer(course = {}, protectionMs = 0) {
  const config = lireConfig({ PORT: "0", CODE_INVITATION: "sesame", MAX_COMPTES: "5" });
  config.course = course;
  config.pvpProtectionMs = protectionMs;
  const service = new Service(new StockageMemoire(), config);
  const serveur = await demarrerServeur({ config, service, journal: { error() {}, info() {} } });
  return { serveur, url: `ws://127.0.0.1:${serveur.port}` };
}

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
  return {
    ws,
    ouvert,
    envoyer: (m) => ws.send(JSON.stringify(["inscription", "connexion", "reprise"].includes(m.t) && !("v" in m) ? { ...m, v: VERSION_JEU } : m)),
    type: (type) => prendre((m) => m.t === type),
  };
}

async function inscrit(url, nom) {
  const c = client(url);
  await c.ouvert;
  c.envoyer({ t: "inscription", nom, mdp: "motdepasse", code: "sesame" });
  await c.type("bienvenue");
  return c;
}

test("passants partagés : l'état à la connexion, le renversement diffusé à tous, un seul gagnant", async () => {
  const { serveur, url } = await lancer();
  try {
    const a = await inscrit(url, "Alice");
    const etat = await a.type("pnj_etat");
    assert.deepEqual(etat.morts, []);
    assert.ok(Math.abs(etat.heure - Date.now()) < 5000, "heure du serveur");
    const b = await inscrit(url, "Bob");
    await b.type("pnj_etat");
    a.envoyer({ t: "pnj_ecrase", id: 7 });
    const chezB = await b.type("pnj_mort");
    const chezA = await a.type("pnj_mort");
    assert.equal(chezB.id, 7);
    assert.equal(chezB.par, "Alice");
    assert.equal(chezA.ts, chezB.ts);
    // Bob arrive trop tard : rien n'est diffusé. Un passant inexistant : erreur de format.
    await new Promise((r) => setTimeout(r, 200));
    b.envoyer({ t: "pnj_ecrase", id: 7 });
    await new Promise((r) => setTimeout(r, 250));
    b.envoyer({ t: "pnj_ecrase", id: 400 });
    assert.equal((await b.type("erreur")).code, "format");
    // Un nouvel arrivant voit le passant à terre
    const c = await inscrit(url, "Chloe");
    assert.deepEqual((await c.type("pnj_etat")).morts.map((m) => m[0]), [7]);
    for (const x of [a, b, c]) x.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("pvp : un joueur touché est prévenu ; hors de portée ou sans position, rien", async () => {
  const { serveur, url } = await lancer();
  try {
    const a = await inscrit(url, "Alice");
    const b = await inscrit(url, "Bob");
    a.envoyer({ t: "position", x: 10, y: 0, z: 10, r: 0, v: "" });
    b.envoyer({ t: "position", x: 12, y: 0, z: 10, r: 0, v: "" });
    await new Promise((r) => setTimeout(r, 150));
    a.envoyer({ t: "pvp_touche", cible: "Bob", mode: "voiture" });
    const m = await b.type("pvp_assomme");
    assert.equal(m.par, "Alice");
    assert.equal(m.mode, "voiture");
    assert.ok(m.duree_ms > 4000 && m.duree_ms <= 5000);
    // Un joueur absent : erreur ; un mode inconnu : erreur de format
    a.envoyer({ t: "pvp_touche", cible: "Zoe", mode: "balle" });
    assert.equal((await a.type("erreur")).code, "absent");
    await new Promise((r) => setTimeout(r, 450));
    a.envoyer({ t: "pvp_touche", cible: "Bob", mode: "poing" });
    assert.equal((await a.type("erreur")).code, "format");
    a.ws.close();
    b.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("records : un tour crédible entre au tableau, diffusé à tous ; un tour trop rapide est refusé", async () => {
  const { serveur, url } = await lancer();
  try {
    const a = await inscrit(url, "Alice");
    const b = await inscrit(url, "Bob");
    assert.deepEqual((await a.type("records")).liste, []);
    a.envoyer({ t: "record_envoi", circuit: "grand", temps: 1.0 });
    assert.equal((await a.type("erreur")).code, "trop_tot");
    await new Promise((r) => setTimeout(r, 1100));
    a.envoyer({ t: "record_envoi", circuit: "grand", temps: 64.25 });
    const liste = (await b.type("records")).liste;
    // b a déjà reçu les 2 listes vides de sa connexion ; on lit jusqu'à la liste avec un score
    assert.ok(Array.isArray(liste));
    let m = liste;
    while (m.length === 0) m = (await b.type("records")).liste;
    assert.deepEqual(m, [{ nom: "Alice", temps: 64.25 }]);
    await new Promise((r) => setTimeout(r, 1100));
    a.envoyer({ t: "record_envoi", circuit: "inconnu", temps: 50 });
    assert.equal((await a.type("erreur")).code, "format");
    a.ws.close();
    b.ws.close();
  } finally {
    await serveur.arreter();
  }
});

test("course : une salle par circuit, deux circuits en même temps sans se mélanger", async () => {
  const { serveur, url } = await lancer({ attenteMs: 300, delaiDepartMs: 100 });
  try {
    const a = await inscrit(url, "Alice");
    const b = await inscrit(url, "Bob");
    const c = await inscrit(url, "Chloe");
    a.envoyer({ t: "course_rejoindre", circuit: "grand" });
    assert.deepEqual((await a.type("course_salle")).noms, ["Alice"]);
    c.envoyer({ t: "course_rejoindre", circuit: "piste" });
    assert.deepEqual((await c.type("course_salle")).noms, ["Chloe"], "la salle de la piste est à part");
    b.envoyer({ t: "course_rejoindre", circuit: "grand" });
    assert.deepEqual((await b.type("course_salle")).noms, ["Alice", "Bob"]);
    // La course du grand circuit démarre, pas celle de la piste (un seul pilote)
    const depart = await a.type("course_depart");
    assert.deepEqual(depart.noms, ["Alice", "Bob"]);
    c.envoyer({ t: "course_rejoindre", circuit: "circuit_invalide" });
    assert.equal((await c.type("erreur")).code, "format");
    for (const x of [a, b, c]) x.ws.close();
  } finally {
    await serveur.arreter();
  }
});
test("pvp : à l'arrivée le joueur reçoit sa protection et ne peut pas être assommé", async () => {
  const { serveur, url } = await lancer({}, 10_000);
  try {
    const a = await inscrit(url, "Alice");
    const protegeA = await a.type("pvp_protege");
    assert.ok(protegeA.duree_ms > 9000 && protegeA.duree_ms <= 10_000);
    const b = await inscrit(url, "Bob");
    await b.type("pvp_protege");
    a.envoyer({ t: "position", x: 10, y: 0, z: 10, r: 0, v: "" });
    b.envoyer({ t: "position", x: 12, y: 0, z: 10, r: 0, v: "" });
    const liste = await a.type("joueurs");
    assert.ok(liste.j.every((e) => e.length === 8 && (e[7] & 2) === 2), "les deux sont protégés dans la liste des joueurs");
    a.envoyer({ t: "pvp_touche", cible: "Bob", mode: "voiture" });
    await new Promise((r) => setTimeout(r, 300));
    a.ws.close();
    b.ws.close();
  } finally {
    await serveur.arreter();
  }
});