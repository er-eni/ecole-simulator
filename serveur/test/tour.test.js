import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { Tour, RECONSTRUCTION_MS, CASSURE_MIN, CASSURE_MAX } from "../src/tour.js";

test("tour : à terre trois minutes, puis reconstruite", () => {
  const t = new Tour();
  assert.equal(t.etat(1000), null);
  assert.equal(t.percuter({ h: 50, s: -3, px: 20, pz: 0 }, 1000), true);
  assert.deepEqual(t.etat(3000), { t: "tour", age: 2000, h: CASSURE_MAX, s: -1, px: 8, pz: 0 });
  assert.equal(t.percuter({ h: 20, s: 1, px: 0, pz: 0 }, 5000), false, "déjà à terre");
  assert.equal(t.etat(1000 + RECONSTRUCTION_MS), null);
  assert.equal(t.percuter({ h: 2, s: 1, px: 0, pz: 0 }, 1000 + RECONSTRUCTION_MS), true);
  assert.equal(t.etat(1000 + RECONSTRUCTION_MS).h, CASSURE_MIN);
});

test("tour : messages truqués refusés", () => {
  const t = new Tour();
  for (const m of [{}, { h: "20", s: 1, px: 0, pz: 0 }, { h: 20, s: 1, px: Infinity, pz: 0 }]) assert.equal(t.percuter(m, 0), false);
  assert.equal(t.etat(0), null);
});

test("tour : mêmes réglages que dans le jeu", () => {
  const gd = readFileSync(new URL("../../data/equilibrage.gd", import.meta.url), "utf8");
  const lire = (nom) => Number(gd.match(new RegExp(`const ${nom}: float = ([\\d.]+)`))[1]);
  assert.equal(lire("TOUR_RECONSTRUCTION_S") * 1000, RECONSTRUCTION_MS);
  assert.equal(lire("TOUR_CASSURE_MIN"), CASSURE_MIN);
  assert.equal(lire("TOUR_CASSURE_MAX"), CASSURE_MAX);
});
