// Tests du service des comptes (stockage en mémoire, horloge simulée).

import test from "node:test";
import assert from "node:assert/strict";
import { lireConfig } from "../src/config.js";
import { StockageMemoire } from "../src/stockage_memoire.js";
import { Service, ErreurJeu } from "../src/service.js";
import { hacher, verifier } from "../src/mots_de_passe.js";
import { nomValide, mdpValide } from "../src/validation.js";
import { Limiteur } from "../src/limiteur.js";

const JOUR = 24 * 60 * 60 * 1000;

function creer(env = {}) {
  const config = lireConfig({ CODE_INVITATION: "sesame", MAX_COMPTES: "3", ...env });
  const horloge = { t: 1_000_000_000_000 };
  const stockage = new StockageMemoire();
  const service = new Service(stockage, config, () => horloge.t);
  return { service, stockage, horloge, config };
}

async function attendCode(promesse, code) {
  await assert.rejects(promesse, (e) => e instanceof ErreurJeu && e.code === code, `code attendu : ${code}`);
}

test("mots de passe : hachage et vérification", async () => {
  const h = await hacher("secret123");
  assert.ok(h.startsWith("scrypt$"));
  assert.ok(!h.includes("secret123"));
  assert.equal(await verifier("secret123", h), true);
  assert.equal(await verifier("autre", h), false);
  assert.notEqual(h, await hacher("secret123"), "le sel change à chaque fois");
});

test("validation des noms et mots de passe", () => {
  assert.equal(nomValide("Marie_42"), true);
  assert.equal(nomValide("ab"), false);
  assert.equal(nomValide("a".repeat(17)), false);
  assert.equal(nomValide("avec espace"), false);
  assert.equal(nomValide("éléphant"), false);
  assert.equal(mdpValide("123456"), true);
  assert.equal(mdpValide("12345"), false);
  assert.equal(mdpValide(42), false);
});

test("limiteur : bloque après le maximum, puis se libère avec le temps", () => {
  let t = 0;
  const l = new Limiteur(2, 1000, () => t);
  l.echec("a");
  assert.equal(l.bloque("a"), false);
  l.echec("a");
  assert.equal(l.bloque("a"), true);
  assert.equal(l.bloque("b"), false);
  t = 1500;
  assert.equal(l.bloque("a"), false);
});

test("inscription : réussit puis refuse le doublon (sans tenir compte de la casse)", async () => {
  const { service } = creer();
  const r = await service.inscription({ nom: "Marie", mdp: "motdepasse", code: "sesame", ip: "1.1.1.1" });
  assert.equal(r.compte.nom, "Marie");
  assert.ok(r.jeton.length >= 32);
  assert.equal(r.sauvegarde, null);
  await attendCode(service.inscription({ nom: "marie", mdp: "motdepasse", code: "sesame", ip: "1.1.1.1" }), "nom_pris");
});

test("inscription : mauvais code, nom ou mot de passe invalides", async () => {
  const { service } = creer();
  await attendCode(service.inscription({ nom: "Marie", mdp: "motdepasse", code: "faux", ip: "2.2.2.2" }), "code_invitation");
  await attendCode(service.inscription({ nom: "M", mdp: "motdepasse", code: "sesame", ip: "2.2.2.2" }), "nom_invalide");
  await attendCode(service.inscription({ nom: "Marie", mdp: "court", code: "sesame", ip: "2.2.2.2" }), "mdp_invalide");
});

test("inscription fermée quand aucun code d'invitation n'est réglé", async () => {
  const { service } = creer({ CODE_INVITATION: "" });
  await attendCode(service.inscription({ nom: "Marie", mdp: "motdepasse", code: "", ip: "3.3.3.3" }), "code_invitation");
});

test("limite du nombre de comptes", async () => {
  const { service } = creer();
  for (const nom of ["Ana", "Bob", "Cle"]) {
    await service.inscription({ nom, mdp: "motdepasse", code: "sesame", ip: "4.4.4.4" });
  }
  await attendCode(service.inscription({ nom: "Dan", mdp: "motdepasse", code: "sesame", ip: "4.4.4.4" }), "complet");
});

test("inscriptions simultanées : jamais plus de comptes que la limite", async () => {
  const { service, stockage } = creer({ MAX_COMPTES: "2" });
  const essais = ["Ana", "Bob", "Cle", "Dan", "Eva"].map((nom) =>
    service.inscription({ nom, mdp: "motdepasse", code: "sesame", ip: "5.5.5.5" }).then(() => "ok", (e) => e.code),
  );
  const resultats = await Promise.all(essais);
  assert.equal(resultats.filter((r) => r === "ok").length, 2);
  assert.equal(await stockage.compter(), 2);
});

test("connexion : bon et mauvais mot de passe, nom inconnu", async () => {
  const { service } = creer();
  await service.inscription({ nom: "Marie", mdp: "motdepasse", code: "sesame", ip: "6.6.6.6" });
  const ok = await service.connexion({ nom: "MARIE", mdp: "motdepasse", ip: "6.6.6.6" });
  assert.equal(ok.compte.nom, "Marie");
  await attendCode(service.connexion({ nom: "Marie", mdp: "mauvais1", ip: "6.6.6.6" }), "identifiants");
  await attendCode(service.connexion({ nom: "Inconnu", mdp: "motdepasse", ip: "6.6.6.6" }), "identifiants");
});

test("connexion : cinq échecs bloquent, même avec le bon mot de passe", async () => {
  const { service } = creer();
  await service.inscription({ nom: "Marie", mdp: "motdepasse", code: "sesame", ip: "7.7.7.7" });
  for (let i = 0; i < 5; i++) {
    await attendCode(service.connexion({ nom: "Marie", mdp: "mauvais1", ip: `9.9.9.${i}` }), "identifiants");
  }
  // Autre adresse, même compte : le blocage porte sur le nom.
  await attendCode(service.connexion({ nom: "Marie", mdp: "motdepasse", ip: "8.8.8.8" }), "trop_de_tentatives");
});

test("une nouvelle connexion invalide l'ancien jeton (une seule session)", async () => {
  const { service } = creer();
  const a = await service.inscription({ nom: "Marie", mdp: "motdepasse", code: "sesame", ip: "1.2.3.4" });
  const b = await service.connexion({ nom: "Marie", mdp: "motdepasse", ip: "1.2.3.4" });
  assert.notEqual(a.jeton, b.jeton);
  await attendCode(service.reprise({ jeton: a.jeton, ip: "1.2.3.4" }), "session_expiree");
  const r = await service.reprise({ jeton: b.jeton, ip: "1.2.3.4" });
  assert.equal(r.compte.nom, "Marie");
});

test("sauvegarde : enregistrée, relue à la connexion, refusée si invalide ou trop grosse", async () => {
  const { service } = creer({});
  const { compte } = await service.inscription({ nom: "Marie", mdp: "motdepasse", code: "sesame", ip: "1.2.3.4" });
  await service.sauvegarder(compte, { version: 11, horodatage: 5, etat: { argent: 42 } });
  const c = await service.connexion({ nom: "Marie", mdp: "motdepasse", ip: "1.2.3.4" });
  assert.equal(c.sauvegarde.donnees.etat.argent, 42);
  await attendCode(service.sauvegarder(compte, "pas un objet"), "format");
  await attendCode(service.sauvegarder(compte, { version: 11 }), "format");
  await attendCode(service.sauvegarder(compte, { version: 11, etat: { gros: "x".repeat(600 * 1024) } }), "trop_gros");
});

test("purge : un compte inactif plus de 14 jours disparaît avec sa sauvegarde, les autres restent", async () => {
  const { service, stockage, horloge } = creer();
  const a = await service.inscription({ nom: "Ana", mdp: "motdepasse", code: "sesame", ip: "1.1.1.1" });
  await service.inscription({ nom: "Bob", mdp: "motdepasse", code: "sesame", ip: "1.1.1.1" });
  await service.sauvegarder(a.compte, { version: 11, etat: {} });
  horloge.t += 10 * JOUR;
  await service.connexion({ nom: "Bob", mdp: "motdepasse", ip: "1.1.1.1" }); // Bob reste actif
  horloge.t += 5 * JOUR; // Ana : 15 jours sans activité, Bob : 5
  const supprimes = await service.purger();
  assert.deepEqual(supprimes, ["Ana"]);
  assert.equal(await stockage.trouverParCle("ana"), null);
  assert.equal(await stockage.lireSauvegarde(a.compte.id), null);
  assert.ok(await stockage.trouverParCle("bob"));
});

test("purge : une connexion tardive à un compte expiré échoue et libère le nom", async () => {
  const { service, horloge } = creer();
  await service.inscription({ nom: "Ana", mdp: "motdepasse", code: "sesame", ip: "1.1.1.1" });
  horloge.t += 15 * JOUR;
  await attendCode(service.connexion({ nom: "Ana", mdp: "motdepasse", ip: "1.1.1.1" }), "identifiants");
  const neuf = await service.inscription({ nom: "Ana", mdp: "autrechose", code: "sesame", ip: "1.1.1.1" });
  assert.equal(neuf.compte.nom, "Ana");
});

test("l'activité est rafraîchie par les sauvegardes", async () => {
  const { service, horloge } = creer();
  const { compte } = await service.inscription({ nom: "Ana", mdp: "motdepasse", code: "sesame", ip: "1.1.1.1" });
  horloge.t += 13 * JOUR;
  await service.sauvegarder(compte, { version: 11, etat: {} });
  horloge.t += 13 * JOUR;
  assert.deepEqual(await service.purger(), []);
});


test("parcelles : attribuées dans l'ordre, libérées à la suppression, reprises par les anciens comptes", async () => {
  const { service, stockage, horloge } = creer({ MAX_COMPTES: "3" });
  const a = await service.inscription({ nom: "Alice", mdp: "motdepasse", code: "sesame", ip: "1" });
  const b = await service.inscription({ nom: "Bob", mdp: "motdepasse", code: "sesame", ip: "1" });
  assert.deepEqual([a.compte.parcelle, b.compte.parcelle], [0, 1]);
  // Alice part (inactivité) : sa parcelle est reprise par le suivant, Bob garde la sienne.
  horloge.t += 15 * JOUR;
  await stockage.majActivite(b.compte.id, horloge.t);
  const c = await service.inscription({ nom: "Chloe", mdp: "motdepasse", code: "sesame", ip: "1" });
  assert.equal(c.compte.parcelle, 0);
  const connexion = await service.connexion({ nom: "Bob", mdp: "motdepasse", ip: "1" });
  assert.equal(connexion.compte.parcelle, 1);
  // Un compte d'avant les parcelles en reçoit une à sa connexion.
  const ancien = await stockage.creer({ cle: "ancien", nom: "Ancien", mdpHash: await hacher("motdepasse"), jetonHash: "x", estAdmin: false, maintenant: horloge.t });
  assert.equal(ancien.parcelle, null);
  const reprise = await service.connexion({ nom: "Ancien", mdp: "motdepasse", ip: "2" });
  assert.equal(reprise.compte.parcelle, 2);
  const liste = await service.listerParcelles();
  assert.deepEqual(liste.map((l) => [l.p, l.nom]), [[0, "Chloe"], [1, "Bob"], [2, "Ancien"]]);
});

test("l'école actuelle est lue dans la sauvegarde et refusée si elle est bizarre", async () => {
  const { service } = creer();
  const { compte } = await service.inscription({ nom: "Alice", mdp: "motdepasse", code: "sesame", ip: "1" });
  await service.sauvegarder(compte, { version: 11, etat: { ecole_actuelle: "rennes" } });
  assert.equal((await service.listerParcelles())[0].ecole, "rennes");
  await service.sauvegarder(compte, { version: 11, etat: { ecole_actuelle: "<script>" } });
  assert.equal((await service.listerParcelles())[0].ecole, "rennes");
});

test("le lac débloqué se voit sur la parcelle", async () => {
  const { service } = creer();
  const { compte } = await service.inscription({ nom: "Alice", mdp: "motdepasse", code: "sesame", ip: "1" });
  assert.equal((await service.listerParcelles())[0].lac, false);
  await service.sauvegarder(compte, { version: 14, etat: { ecole_actuelle: "nantes", renaissance: { boosts: { lac: 1 } } } });
  assert.equal((await service.listerParcelles())[0].lac, true);
  assert.equal(compte.lac, true);
});

test("administrateur : le compte nommé ADMIN_NOM l'est, jamais purgé, les autres sont refusés", async () => {
  const { service, stockage, horloge } = creer({ ADMIN_NOM: "Chef", MAX_COMPTES: "5" });
  const chef = (await service.inscription({ nom: "chef", mdp: "motdepasse", code: "sesame", ip: "1" })).compte;
  const marie = (await service.inscription({ nom: "Marie", mdp: "motdepasse", code: "sesame", ip: "1" })).compte;
  assert.equal(chef.estAdmin, true);
  assert.equal(marie.estAdmin, false);
  assert.equal(chef.parcelle, 0, "l'admin joue aussi : il a une parcelle");

  await attendCode(service.adminJoueurs(marie), "interdit");
  await attendCode(service.adminOrdre(marie, "Marie", { type: "argent", montant: 5 }), "interdit");
  await attendCode(service.adminSupprimer(marie, "chef"), "interdit");

  const liste = await service.adminJoueurs(chef);
  assert.deepEqual(liste.map((l) => [l.nom, l.admin]), [["chef", true], ["Marie", false]]);

  // Après 30 jours sans connexion, Marie est purgée mais pas l'administrateur.
  horloge.t += 30 * JOUR;
  await service.purger();
  assert.equal(await stockage.trouverParCle("marie"), null);
  assert.notEqual(await stockage.trouverParCle("chef"), null);
});

test("administrateur : un compte existant est promu à la connexion, retiré si la variable change", async () => {
  const { stockage, config } = creer({ MAX_COMPTES: "5" });
  const sans = new Service(stockage, config);
  await sans.inscription({ nom: "Chef", mdp: "motdepasse", code: "sesame", ip: "1" });
  assert.equal((await sans.connexion({ nom: "Chef", mdp: "motdepasse", ip: "1" })).compte.estAdmin, false);
  const avec = new Service(stockage, { ...config, adminNom: "chef" });
  assert.equal((await avec.connexion({ nom: "Chef", mdp: "motdepasse", ip: "1" })).compte.estAdmin, true);
  const retire = new Service(stockage, { ...config, adminNom: "" });
  assert.equal((await retire.connexion({ nom: "Chef", mdp: "motdepasse", ip: "1" })).compte.estAdmin, false);
});

test("administrateur : ordres validés, gardés pour les absents, livrés une seule fois", async () => {
  const { service } = creer({ ADMIN_NOM: "Chef", MAX_COMPTES: "5" });
  const chef = (await service.inscription({ nom: "Chef", mdp: "motdepasse", code: "sesame", ip: "1" })).compte;
  await service.inscription({ nom: "Marie", mdp: "motdepasse", code: "sesame", ip: "1" });

  for (const mauvais of [null, {}, { type: "argent", montant: "10" }, { type: "argent", montant: 0 },
    { type: "argent", montant: Infinity }, { type: "argent", montant: 1e13 }, { type: "ecole", ecole: "Paris!" },
    { type: "ecole" }, { type: "autre" }]) {
    await attendCode(service.adminOrdre(chef, "Marie", mauvais), "format");
  }
  await attendCode(service.adminOrdre(chef, "Inconnu", { type: "argent", montant: 5 }), "inconnu");
  await attendCode(service.adminOrdre(chef, "pas valide!", { type: "argent", montant: 5 }), "format");

  const r1 = await service.adminOrdre(chef, "marie", { type: "argent", montant: 1234.6 });
  assert.deepEqual(r1.ordre, { type: "argent", montant: 1235 });
  await service.garderOrdre(r1.cible, r1.ordre);
  const r2 = await service.adminOrdre(chef, "Marie", { type: "ecole", ecole: "rennes" });
  await service.garderOrdre(r2.cible, r2.ordre);

  const connexion = await service.connexion({ nom: "Marie", mdp: "motdepasse", ip: "2" });
  assert.deepEqual(connexion.ordres, [{ type: "argent", montant: 1235 }, { type: "ecole", ecole: "rennes" }]);
  const encore = await service.connexion({ nom: "Marie", mdp: "motdepasse", ip: "2" });
  assert.deepEqual(encore.ordres, [], "livrés une seule fois");
});

test("administrateur : suppression d'un joueur, jamais de soi-même", async () => {
  const { service, stockage } = creer({ ADMIN_NOM: "Chef", MAX_COMPTES: "5" });
  const chef = (await service.inscription({ nom: "Chef", mdp: "motdepasse", code: "sesame", ip: "1" })).compte;
  await service.inscription({ nom: "Marie", mdp: "motdepasse", code: "sesame", ip: "1" });
  await attendCode(service.adminSupprimer(chef, "Chef"), "interdit");
  await attendCode(service.adminSupprimer(chef, "Personne"), "inconnu");
  const supprime = await service.adminSupprimer(chef, "marie");
  assert.equal(supprime.nom, "Marie");
  assert.equal(await stockage.trouverParCle("marie"), null);
  // La parcelle de Marie est de nouveau libre pour le prochain inscrit.
  const luc = (await service.inscription({ nom: "Luc", mdp: "motdepasse", code: "sesame", ip: "1" })).compte;
  assert.equal(luc.parcelle, 1);
});

test("visite d'une école : élèves, salles et places lus dans la sauvegarde", async () => {
  const { service } = creer();
  const { compte } = await service.inscription({ nom: "Alice", mdp: "secret1", code: "sesame", ip: "1.1.1.1" });
  await attendCode(service.visiteEcole(9), "parcelle_libre");
  await attendCode(service.visiteEcole(-1), "format");
  await attendCode(service.visiteEcole("x"), "format");
  await service.sauvegarder(compte, {
    version: 13,
    etat: {
      ecole_actuelle: "rennes",
      ecoles: { rennes: { eleves: [{ id: 1, poste: 0, xp: 5 }], salles_debloquees: [true, true, false], postes_installes: [true, true, false, "oui"], confort: ["plantes", 4], profs: 1, argent_secret: 999 } },
      perso: { theme: "bois" },
      argent: 123456,
    },
  });
  const v = await service.visiteEcole(compte.parcelle);
  assert.deepEqual({ ecole: v.ecole, nom: v.nom, theme: v.theme }, { ecole: "rennes", nom: "Alice", theme: "bois" });
  assert.deepEqual(v.etat.eleves, [{ id: 1, poste: 0, xp: 5 }]);
  assert.deepEqual(v.etat.postes_installes, [true, true, false, false]);
  assert.deepEqual(v.etat.confort, ["plantes"]);
  // Rien de personnel ni d'inattendu ne sort de la sauvegarde.
  assert.ok(!JSON.stringify(v).includes("123456") && !("argent_secret" in v.etat));
});
