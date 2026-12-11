// Hachage des mots de passe avec scrypt (intégré à Node, aucune dépendance).
// Format stocké : « scrypt$<sel en hexa>$<empreinte en hexa> ».

import { randomBytes, scrypt, timingSafeEqual, createHash } from "node:crypto";

const LONGUEUR = 64;
// Coût modéré : le serveur gratuit a peu de mémoire.
const OPTIONS = { N: 16384, r: 8, p: 1, maxmem: 64 * 1024 * 1024 };

function deriver(motDePasse, sel) {
  return new Promise((resolve, reject) => {
    scrypt(motDePasse, sel, LONGUEUR, OPTIONS, (erreur, cle) => (erreur ? reject(erreur) : resolve(cle)));
  });
}

export async function hacher(motDePasse) {
  const sel = randomBytes(16);
  const cle = await deriver(motDePasse, sel);
  return `scrypt$${sel.toString("hex")}$${cle.toString("hex")}`;
}

export async function verifier(motDePasse, stocke) {
  const morceaux = String(stocke).split("$");
  if (morceaux.length !== 3 || morceaux[0] !== "scrypt") return false;
  const attendu = Buffer.from(morceaux[2], "hex");
  const obtenu = await deriver(motDePasse, Buffer.from(morceaux[1], "hex"));
  return attendu.length === obtenu.length && timingSafeEqual(attendu, obtenu);
}

// Jeton de session : valeur aléatoire donnée au joueur, seule son empreinte est gardée en base.
export function nouveauJeton() {
  return randomBytes(32).toString("hex");
}

export function empreinteJeton(jeton) {
  return createHash("sha256").update(String(jeton)).digest("hex");
}
