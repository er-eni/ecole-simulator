// Tests de la salle de course (horloge simulée).

import test from "node:test";
import assert from "node:assert/strict";
import { Salle, normaliserPositionCourse, ATTENTE_MS, DELAI_DEPART_MS, FIN_MS, TOURS, TEMPS_MIN_TOUR_MS, MAX_PILOTES } from "../src/courses.js";
import { ErreurJeu } from "../src/service.js";

const pilote = (id, nom) => ({ id, nom });

function creer() {
  const h = { t: 1_000_000 };
  return { salle: new Salle(() => h.t), h };
}

function code(fn) {
  try {
    fn();
  } catch (e) {
    assert.ok(e instanceof ErreurJeu);
    return e.code;
  }
  return null;
}

test("positions de course : valeurs sûres seulement", () => {
  assert.deepEqual(normaliserPositionCourse({ x: 1.234, z: -5, r: 0.5, v: "kart" }), [1.23, -5, 0.5, "kart"]);
  assert.deepEqual(normaliserPositionCourse({ x: 0, z: 0, r: 0, v: "<b>" }), [0, 0, 0, ""]);
  for (const mauvais of [null, {}, { x: 999, z: 0, r: 0 }, { x: "1", z: 0, r: 0 }, { x: 0, z: NaN, r: 0 }, { x: 0, z: 0, r: 99 }]) {
    assert.equal(normaliserPositionCourse(mauvais), null);
  }
});

test("on attend un deuxième pilote, puis le compte à rebours part", () => {
  const { salle, h } = creer();
  assert.equal(salle.rejoindre(pilote(1, "Alice")), true);
  assert.equal(salle.rejoindre(pilote(1, "Alice")), false, "déjà dans la salle");
  assert.equal(salle.description().depart_dans, -1);
  h.t += 600_000;
  assert.deepEqual(salle.maj(), [], "seul : pas de départ, même longtemps après");
  salle.rejoindre(pilote(2, "Bob"));
  assert.equal(salle.description().depart_dans, ATTENTE_MS);
  h.t += ATTENTE_MS - 1;
  assert.deepEqual(salle.maj(), []);
  h.t += 1;
  const [ev] = salle.maj();
  assert.deepEqual([ev.type, ev.noms, ev.dans], ["depart", ["Alice", "Bob"], DELAI_DEPART_MS]);
  assert.equal(code(() => salle.rejoindre(pilote(3, "Chloe"))), "course_en_cours");
});

test("le départ est annulé si on retombe à un seul pilote", () => {
  const { salle, h } = creer();
  salle.rejoindre(pilote(1, "Alice"));
  salle.rejoindre(pilote(2, "Bob"));
  assert.equal(salle.quitter(2), true);
  assert.equal(salle.description().depart_dans, -1);
  h.t += ATTENTE_MS + 10;
  assert.deepEqual(salle.maj(), []);
  assert.equal(salle.quitter(2), false);
  salle.rejoindre(pilote(3, "Chloe"));
  assert.equal(salle.description().depart_dans, ATTENTE_MS, "nouveau compte à rebours complet");
});

test("salle pleine", () => {
  const { salle } = creer();
  for (let i = 1; i <= MAX_PILOTES; i++) salle.rejoindre(pilote(i, `P${i}`));
  assert.equal(code(() => salle.rejoindre(pilote(99, "Trop"))), "complet");
});

function lancerCourse(n = 3) {
  const { salle, h } = creer();
  for (let i = 1; i <= n; i++) salle.rejoindre(pilote(i, `P${i}`));
  h.t += ATTENTE_MS;
  salle.maj();
  return { salle, h };
}

test("arrivées : classées dans l'ordre d'arrivée au serveur, temps mesuré depuis le départ", () => {
  const { salle, h } = lancerCourse();
  assert.equal(code(() => salle.arrivee(1)), "trop_tot", "avant même le départ ou trop vite");
  h.t += DELAI_DEPART_MS + TOURS * TEMPS_MIN_TOUR_MS;
  const a = salle.arrivee(2);
  assert.deepEqual([a.nom, a.rang, a.temps], ["P2", 1, TOURS * TEMPS_MIN_TOUR_MS]);
  h.t += 3000;
  assert.equal(salle.arrivee(1).rang, 2);
  assert.equal(code(() => salle.arrivee(1)), "format", "une seule arrivée par pilote");
  assert.equal(code(() => salle.arrivee(77)), "pas_de_course", "pas dans la course");
});

test("fin : tout le monde arrivé, ou temps écoulé après la première arrivée", () => {
  const { salle, h } = lancerCourse();
  h.t += DELAI_DEPART_MS + TOURS * TEMPS_MIN_TOUR_MS;
  salle.arrivee(3);
  h.t += 1000;
  salle.arrivee(1);
  assert.deepEqual(salle.maj(), [], "P2 court encore");
  h.t += FIN_MS;
  const [fin] = salle.maj();
  assert.equal(fin.type, "fin");
  assert.deepEqual(fin.classement.map((c) => [c.nom, c.rang]), [["P3", 1], ["P1", 2], ["P2", 0]], "P2 n'a pas fini");
  assert.equal(fin.classement[2].temps, null);
  assert.equal(salle.etat, "attente", "la salle est de nouveau libre");
  assert.equal(salle.pilotes.length, 0);
});

test("fin quand tous ont fini, ou quand tous sont partis", () => {
  const a = lancerCourse(2);
  a.h.t += DELAI_DEPART_MS + TOURS * TEMPS_MIN_TOUR_MS;
  a.salle.arrivee(1);
  a.salle.arrivee(2);
  assert.equal(a.salle.maj()[0].type, "fin");

  const b = lancerCourse(2);
  b.salle.quitter(1);
  assert.deepEqual(b.salle.maj(), [], "P2 court encore");
  b.salle.quitter(2);
  const [fin] = b.salle.maj();
  assert.deepEqual(fin.classement.map((c) => c.rang), [0, 0]);
});