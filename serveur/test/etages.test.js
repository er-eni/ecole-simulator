import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { Etages, NB_ETAGES, PRIX_BASE, SURENCHERE, INTERVALLE_MIN_MS, prixAchat, ETAGES_MAX } from "../src/etages.js";
import { StockageMemoire } from "../src/stockage_memoire.js";

const alice = { id: 1, nom: "Alice" };
const bob = { id: 2, nom: "Bob" };

test("étages : libre au prix de base, puis racheté 1,2 fois, sans remboursement", async () => {
  const stockage = new StockageMemoire();
  const e = new Etages(stockage);
  assert.deepEqual(await e.acheter(alice, 3, PRIX_BASE, 1000), { ok: true, e: 3, prix: PRIX_BASE, ancien: "" });
  assert.equal((await e.acheter(alice, 3, prixAchat(PRIX_BASE), 2000)).raison, "deja");
  assert.equal((await e.acheter(bob, 3, PRIX_BASE, 3000)).raison, "prix", "le prix vu à l'écran n'est plus le bon");
  assert.deepEqual(await e.acheter(bob, 3, 12_000_000, 4000), { ok: true, e: 3, prix: 12_000_000, ancien: "Alice" });
  assert.deepEqual(await e.etat(), [{ e: 3, nom: "Bob", paye: 12_000_000 }]);
  assert.equal((await e.acheter(alice, 3, 14_400_000, 5000)).ok, true, "et ainsi de suite");
});

test("étages : demandes refusées", async () => {
  const e = new Etages(new StockageMemoire());
  for (const mauvais of [-1, NB_ETAGES, 1.5, "2", undefined]) assert.equal((await e.acheter(alice, mauvais, PRIX_BASE, 1000)).raison, "format");
  assert.equal((await e.acheter(alice, 0, "cher", 1000)).raison, "format");
  assert.equal((await e.acheter(alice, 0, PRIX_BASE, 10_000)).ok, true);
  assert.equal((await e.acheter(alice, 1, PRIX_BASE, 10_000 + INTERVALLE_MIN_MS - 1)).raison, "trop_rapide");
});

test("étages : deux acheteurs au même instant, un seul l'emporte ; un compte supprimé libère ses étages", async () => {
  const stockage = new StockageMemoire();
  const e = new Etages(stockage);
  const [a, b] = await Promise.all([e.acheter(alice, 0, PRIX_BASE, 1000), e.acheter(bob, 0, PRIX_BASE, 1000)]);
  assert.equal([a, b].filter((r) => r.ok).length, 1);
  await stockage.supprimer(a.ok ? alice.id : bob.id);
  assert.deepEqual(await e.etat(), []);
});

test("étages : trois appartements par joueur au plus, même en rachetant", async () => {
  const e = new Etages(new StockageMemoire());
  for (let i = 0; i < ETAGES_MAX; i++) assert.equal((await e.acheter(alice, i, PRIX_BASE, 1000 * (i + 1))).ok, true);
  assert.equal((await e.acheter(alice, 5, PRIX_BASE, 10_000)).raison, "max");
  assert.equal((await e.acheter(bob, 5, PRIX_BASE, 11_000)).ok, true);
  assert.equal((await e.acheter(alice, 5, prixAchat(PRIX_BASE), 12_000)).raison, "max");
  assert.equal((await e.acheter(bob, 0, prixAchat(PRIX_BASE), 13_000)).ok, true);
  assert.equal((await e.acheter(alice, 6, PRIX_BASE, 14_000)).ok, true, "une place s'est libérée");
});

test("étages : mêmes prix que le jeu", () => {
  const gd = readFileSync(new URL("../../data/equilibrage.gd", import.meta.url), "utf8");
  const tour = readFileSync(new URL("../../core/regles_tour.gd", import.meta.url), "utf8");
  assert.equal(Number(/TOUR_ETAGE_PRIX: float = ([\d.]+)/.exec(gd)[1]), PRIX_BASE);
  assert.equal(Number(/TOUR_ETAGE_SURENCHERE: float = ([\d.]+)/.exec(gd)[1]), SURENCHERE);
  assert.equal(Number(/const ETAGES := (\d+)/.exec(tour)[1]), NB_ETAGES);
  assert.equal(Number(/TOUR_ETAGES_MAX: int = (\d+)/.exec(gd)[1]), ETAGES_MAX);
});
