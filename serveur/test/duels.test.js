// Tests des défis et parties de pétanque à deux (logique pure).

import test from "node:test";
import assert from "node:assert/strict";
import { Duels, normaliserCoup, normaliserEtat, miseValide, DUREE_DEFI_MS } from "../src/duels.js";
import { ErreurJeu } from "../src/service.js";

const alice = { id: 1, nom: "Alice" };
const bob = { id: 2, nom: "Bob" };
const chloe = { id: 3, nom: "Chloe" };

function code(fn) {
  try {
    fn();
  } catch (e) {
    assert.ok(e instanceof ErreurJeu);
    return e.code;
  }
  return null;
}

test("coups et états : seules les valeurs sûres passent", () => {
  assert.deepEqual(normaliserCoup({ angle: 0.123456789, puissance: 0.5, tir: false }), { angle: 0.12346, puissance: 0.5, tir: false });
  for (const mauvais of [null, {}, { angle: 9, puissance: 0.5, tir: true }, { angle: 0, puissance: 2, tir: true },
    { angle: 0, puissance: 0.5, tir: "oui" }, { angle: NaN, puissance: 0.5, tir: true }, { angle: "0", puissance: 0.5, tir: true }]) {
    assert.equal(normaliserCoup(mauvais), null);
  }
  assert.deepEqual(normaliserEtat([[-1, 0.5, 7, 0], [0, 1, 2, 1]]), [[-1, 0.5, 7, 0], [0, 1, 2, 1]]);
  assert.equal(normaliserEtat([]), null);
  assert.equal(normaliserEtat([[2, 0, 0, 0]]), null);
  assert.equal(normaliserEtat([[0, 999, 0, 0]]), null);
  assert.equal(normaliserEtat([[0, 0, 0]]), null);
  assert.equal(normaliserEtat(new Array(13).fill([0, 0, 0, 0])), null);
  assert.ok(miseValide(0) && miseValide(500));
  assert.ok(!miseValide(-1) && !miseValide(1.5) && !miseValide("5") && !miseValide(1e12));
});

test("défi accepté : une partie, le défieur est l'équipe 0", () => {
  const d = new Duels();
  d.defier(alice, bob, 100);
  const partie = d.repondre(bob, alice.id, true);
  assert.equal(partie.a.nom, "Alice");
  assert.equal(partie.mise, 100);
  assert.ok(Number.isInteger(partie.graine));
  assert.equal(d.enPartie(1) && d.enPartie(2), true);
  assert.equal(d.coup(1).nom, "Bob");
  assert.equal(d.relais(2).nom, "Alice");
});

test("défi refusé, expiré, ou pour soi-même ; joueur occupé", () => {
  let t = 1000;
  const d = new Duels(() => t);
  assert.equal(code(() => d.defier(alice, alice, 0)), "format");
  assert.equal(code(() => d.defier(alice, bob, -5)), "format");
  d.defier(alice, bob, 0);
  assert.equal(d.repondre(bob, alice.id, false), null);
  assert.equal(code(() => d.repondre(bob, alice.id, true)), "defi_expire", "le défi refusé n'existe plus");
  d.defier(alice, bob, 0);
  t += DUREE_DEFI_MS + 1;
  assert.equal(code(() => d.repondre(bob, alice.id, true)), "defi_expire");
  d.defier(alice, bob, 0);
  assert.equal(code(() => d.repondre(chloe, alice.id, true)), "defi_expire", "seul le destinataire peut répondre");
  d.repondre(bob, alice.id, true);
  assert.equal(code(() => d.defier(chloe, alice, 0)), "occupe");
  assert.equal(code(() => d.defier(bob, chloe, 0)), "occupe");
  assert.equal(code(() => d.coup(chloe.id)), "pas_de_partie");
});

test("résultat : les deux joueurs doivent s'accorder", () => {
  const d = new Duels();
  d.defier(alice, bob, 50);
  const partie = d.repondre(bob, alice.id, true);
  assert.equal(code(() => d.rapport(1, [7])), "format");
  assert.equal(code(() => d.rapport(1, [7, -1])), "format");
  assert.equal(d.rapport(1, [7, 3]), null, "on attend le second rapport");
  const v = d.rapport(2, [7, 3]);
  assert.deepEqual([v.gagnant, v.scores, v.litige], [0, [7, 3], false]);
  assert.equal(d.enPartie(1) || d.enPartie(2), false, "la partie est close");
  assert.equal(partie.terminee, true);

  d.defier(bob, alice, 0);
  d.repondre(alice, bob.id, true);
  d.rapport(1, [2, 7]);
  const litige = d.rapport(2, [7, 2]);
  assert.deepEqual([litige.gagnant, litige.litige], [-1, true], "rapports différents : litige");
});

test("un seul rapport : le verdict de secours se contente de lui", () => {
  const d = new Duels();
  d.defier(alice, bob, 0);
  const partie = d.repondre(bob, alice.id, true);
  d.rapport(2, [4, 7]);
  const v = d.verdict(partie);
  assert.deepEqual([v.gagnant, v.scores], [1, [4, 7]]);
  assert.equal(d.enPartie(2), false);
});

test("départ : annulée avant le premier coup, sinon le fuyard perd", () => {
  const d = new Duels();
  d.defier(alice, bob, 20);
  d.repondre(bob, alice.id, true);
  const tot = d.quitter(2);
  assert.deepEqual([tot.adversaire.nom, tot.annule], ["Alice", true]);
  assert.equal(d.quitter(2), null, "déjà parti");

  d.defier(alice, bob, 20);
  d.repondre(bob, alice.id, true);
  d.coup(1);
  const tard = d.quitter(1);
  assert.deepEqual([tard.annule, tard.gagnant], [false, 1], "Alice (équipe 0) fuit : Bob gagne");
});

test("les défis d'un joueur qui part sont retirés", () => {
  const d = new Duels();
  d.defier(alice, bob, 0);
  d.defier(chloe, alice, 0);
  const retires = d.annulerDefis(alice.id);
  assert.deepEqual(retires.map((r) => r.versId), [2]);
  assert.equal(code(() => d.repondre(bob, alice.id, true)), "defi_expire");
  assert.equal(code(() => d.repondre(alice, chloe.id, true)), "defi_expire", "ceux qui le visaient aussi");
});