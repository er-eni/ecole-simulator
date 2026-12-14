import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { Presence, VEHICULES_MAX } from "../src/presence.js";

const compte = { id: 1, nom: "Alice", parcelle: 0 };

test("véhicules garés : gardés, rediffusés seulement s'ils changent, oubliés au départ", () => {
  const p = new Presence();
  assert.equal(p.garer(compte, { l: [["air_jet_gros", 400, 0.1, 10, 1], ["tacot", 0, 0, 0, 0]] }), true);
  assert.equal(p.vehiculesSales, true);
  assert.deepEqual(p.instantaneVehicules(), { t: "vehicules", j: [["Alice", [["air_jet_gros", 400, 0.1, 10, 1], ["tacot", 0, 0, 0, 0]]]] });
  p.garer(compte, { l: [["air_jet_gros", 400, 0.1, 10, 1], ["tacot", 0, 0, 0, 0]] });
  assert.equal(p.vehiculesSales, false);
  p.retirer(compte.id);
  assert.equal(p.vehiculesSales, true);
  assert.deepEqual(p.instantaneVehicules().j, []);
});

test("véhicules garés : entrées truquées refusées", () => {
  const p = new Presence();
  assert.equal(p.garer({ id: 2, nom: "Bob", parcelle: null }, { l: [] }), false);
  assert.equal(p.garer(compte, { l: "non" }), false);
  assert.equal(p.garer(compte, { l: Array.from({ length: VEHICULES_MAX + 1 }, () => ["tacot", 0, 0, 0, 0]) }), false);
  p.garer(compte, { l: [["<img>", 0, 0, 0, 0], ["tacot", 9999, 0, 0, 0]] });
  assert.deepEqual(p.instantaneVehicules().j, []);
  p.garer(compte, { l: [["tacot", 0, "0", 0, 0], 5, ["occasion", 1, 0, 1, 0]] });
  assert.deepEqual(p.instantaneVehicules().j, [["Alice", [["occasion", 1, 0, 1, 0]]]]);
  p.garer(compte, { l: [] });
  assert.deepEqual(p.instantaneVehicules().j, []);
});

test("véhicules garés : même limite que dans le jeu", () => {
  const gd = readFileSync(new URL("../../data/equilibrage.gd", import.meta.url), "utf8");
  assert.equal(Number(gd.match(/const VEHICULES_SORTIS_MAX: int = (\d+)/)[1]), VEHICULES_MAX);
});
