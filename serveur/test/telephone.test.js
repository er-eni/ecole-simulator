import { test } from "node:test";
import assert from "node:assert/strict";
import { Telephone, nettoyerSms, SMS_MAX, CONTRAT_INTERVALLE_MS, CIBLE_INTERVALLE_MS, CONTRATS } from "../src/telephone.js";

test("nettoyerSms : espaces, contrôles et longueur", () => {
  assert.equal(nettoyerSms("  salut \n\t toi  "), "salut toi");
  assert.equal(nettoyerSms("a".repeat(500)).length, SMS_MAX);
  assert.equal(nettoyerSms(42), "");
  assert.equal(nettoyerSms("   "), "");
});

test("sms : limite de rythme et refus de soi-même", () => {
  const t = new Telephone();
  assert.equal(t.sms({ de: 1, a: 2, texte: "coucou", maintenant: 10_000 }).ok, true);
  assert.equal(t.sms({ de: 1, a: 2, texte: "encore", maintenant: 10_300 }).raison, "trop_rapide");
  assert.equal(t.sms({ de: 1, a: 2, texte: "ok", maintenant: 11_500 }).ok, true);
  assert.equal(t.sms({ de: 1, a: 1, texte: "moi", maintenant: 20_000 }).raison, "format");
  assert.equal(t.sms({ de: 3, a: 2, texte: "", maintenant: 20_000 }).raison, "format");
});

test("contrat : types connus, soi-même, rythme de l'émetteur et de la cible", () => {
  const t = new Telephone();
  assert.equal(t.contrat({ de: 1, cible: 2, type: "inconnu" }).raison, "format");
  assert.equal(t.contrat({ de: 1, cible: 1, type: "pizza" }).raison, "format");
  assert.equal(t.contrat({ de: 1, cible: 2, type: "pizza", maintenant: 100_000 }).ok, true);
  assert.equal(t.contrat({ de: 1, cible: 3, type: "pizza", maintenant: 100_000 + CONTRAT_INTERVALLE_MS - 1 }).raison, "trop_rapide");
  // un autre joueur vise la même cible trop vite
  assert.equal(t.contrat({ de: 4, cible: 2, type: "blocus", maintenant: 100_000 + CIBLE_INTERVALLE_MS - 1 }).raison, "cible_occupee");
  assert.equal(t.contrat({ de: 4, cible: 2, type: "blocus", maintenant: 100_000 + CIBLE_INTERVALLE_MS + 1 }).ok, true);
});

test("contrat : un seul du même type en cours, jusqu'à sa fin", () => {
  const t = new Telephone();
  assert.equal(t.contrat({ de: 1, cible: 2, type: "blocus", maintenant: 0 }).ok, true);
  assert.equal(t.contrat({ de: 3, cible: 2, type: "blocus", maintenant: 60_000 }).raison, "deja");
  t.terminer(2, "blocus");
  assert.equal(t.contrat({ de: 3, cible: 2, type: "blocus", maintenant: 61_000 }).ok, true);
  assert.equal(t.contrat({ de: 5, cible: 2, type: "blocus", maintenant: 61_000 + CONTRATS.blocus.dureeMs + 1 }).ok, true);
});

test("tueur : jamais sur un joueur protégé ni dans une école", () => {
  const t = new Telephone();
  assert.equal(t.contrat({ de: 1, cible: 2, type: "tueur", etat: { enEcole: true }, maintenant: 0 }).raison, "protege");
  assert.equal(t.contrat({ de: 1, cible: 2, type: "tueur", etat: { protege: true }, maintenant: 0 }).raison, "protege");
  assert.equal(t.contrat({ de: 1, cible: 2, type: "tueur", etat: {}, maintenant: 0 }).ok, true);
  // un refus ne consomme pas le rythme de l'émetteur
  const u = new Telephone();
  u.contrat({ de: 1, cible: 2, type: "tueur", etat: { enEcole: true }, maintenant: 0 });
  assert.equal(u.contrat({ de: 1, cible: 2, type: "pizza", maintenant: 1 }).ok, true);
});

test("oublier : efface les limites d'un joueur", () => {
  const t = new Telephone();
  t.contrat({ de: 1, cible: 2, type: "pizza", maintenant: 0 });
  t.oublier(2);
  assert.equal(t.contrat({ de: 3, cible: 2, type: "pizza", maintenant: 1 }).ok, true);
});
