import { test } from "node:test";
import assert from "node:assert/strict";
import { Chocs, INTERVALLE_MIN_MS, PORTEE_M } from "../src/chocs.js";
import { Presence } from "../src/presence.js";

const alice = { id: 1, nom: "Alice", parcelle: 0 };
const bob = { id: 2, nom: "Bob", parcelle: 1 };
const point = { x: 100, y: 1, z: 100, v: "air_avion" };

function scene() {
  const p = new Presence();
  p.placer(alice, { x: 101, y: 0, z: 100, r: 0, v: "air_helico" });
  p.placer(bob, { x: 300, y: 0, z: 300, r: 0, v: "" });
  p.garer(bob, { l: [["air_avion", 99, 0, 100, 0]] });
  return p;
}

test("chocs : le véhicule à l'arrêt d'un autre, ou celui qu'il conduit", () => {
  assert.equal(new Chocs().signaler(scene(), 1, 2, point, 10_000), true);
  const p = scene();
  p.garer(bob, { l: [] });
  assert.equal(new Chocs().signaler(p, 1, 2, point, 10_000), false, "plus rien à cet endroit");
  p.placer(bob, { x: 98, y: 0, z: 100, r: 0, v: "air_avion" });
  assert.equal(new Chocs().signaler(p, 1, 2, point, 10_000), true);
});

test("chocs : refusés de loin, à pied, ou mal formés", () => {
  const c = new Chocs();
  assert.equal(c.signaler(scene(), 1, 2, { ...point, x: 100 + PORTEE_M * 2 }, 10_000), false);
  const p = scene();
  p.placer(alice, { x: 101, y: 0, z: 100, r: 0, v: "" });
  assert.equal(c.signaler(p, 1, 2, point, 10_000), false, "il faut être au volant");
  assert.equal(c.signaler(scene(), 1, 1, point, 10_000), false);
  assert.equal(c.signaler(scene(), 1, 2, { ...point, v: "<x>" }, 10_000), false);
  assert.equal(c.signaler(scene(), 1, 2, { ...point, y: "haut" }, 10_000), false);
});

test("chocs : les deux jeux signalent le même choc, il n'explose qu'une fois", () => {
  const c = new Chocs();
  const p = scene();
  p.placer(bob, { x: 98, y: 0, z: 100, r: 0, v: "air_avion" });
  assert.equal(c.signaler(p, 1, 2, point, 10_000), true);
  assert.equal(c.signaler(p, 2, 1, { ...point, v: "air_helico" }, 10_200), false);
  assert.equal(c.signaler(p, 1, null, point, 10_300), false, "pas de rafale");
  assert.equal(c.signaler(p, 1, 2, point, 10_000 + INTERVALLE_MIN_MS), true);
});

test("chocs : contre un de ses propres véhicules", () => {
  assert.equal(new Chocs().signaler(scene(), 1, null, point, 10_000), true);
});

test("présence : la place à bord d'un avion de transport est relayée", () => {
  const p = new Presence();
  p.placer(alice, { x: 0, y: 0, z: 0, r: 0, v: "", a: ["Bob", 0.5, 1.5, 2] });
  p.placer(bob, { x: 0, y: 0, z: 0, r: 0, v: "", a: ["Bob", 0.5, 900, 2] });
  const [a, b] = p.instantane().j;
  assert.deepEqual(a[9], ["Bob", 0.5, 1.5, 2]);
  assert.equal(b.length, 9, "une place impossible est ignorée");
});
