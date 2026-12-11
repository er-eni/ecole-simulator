// La course sur le circuit : une seule salle, jusqu'à 10 pilotes. Les pilotes qui rejoignent attendent ;
// dès que deux sont là, un compte à rebours démarre, puis le départ est donné à tous en même temps.
// Le serveur garde l'heure de départ et l'ordre d'arrivée : c'est lui qui fait le classement.
// Logique pure, sans réseau : voir test/courses.test.js.

import { ErreurJeu } from "./service.js";

export const TOURS = 3;
export const MAX_PILOTES = 10;
export const ATTENTE_MS = 20_000;       // entre l'arrivée du 2e pilote et le départ
export const DELAI_DEPART_MS = 4_000;   // feux : entre l'annonce du départ et le « partez »
export const FIN_MS = 60_000;           // temps laissé aux autres après la première arrivée
export const TEMPS_MIN_TOUR_MS = 3_000; // un tour plus rapide n'est pas crédible (circuit d'environ 300 m, voiture la plus rapide 42 m/s)

const VOITURE = /^[a-z0-9_]{0,24}$/;

function nombre(v, min, max) {
  return typeof v === "number" && Number.isFinite(v) && v >= min && v <= max;
}

// Position d'un pilote sur le circuit (coordonnées du circuit, pas du monde) : [x, z, cap, voiture].
export function normaliserPositionCourse(m) {
  if (m === null || typeof m !== "object") return null;
  if (!nombre(m.x, -200, 200) || !nombre(m.z, -200, 200) || !nombre(m.r, -7, 7)) return null;
  const v = typeof m.v === "string" && VOITURE.test(m.v) ? m.v : "";
  return [Math.round(m.x * 100) / 100, Math.round(m.z * 100) / 100, Math.round(m.r * 100) / 100, v];
}

export class Salle {
  constructor(horloge = () => Date.now(), options = {}) {
    this.horloge = horloge;
    this.o = { tours: TOURS, attenteMs: ATTENTE_MS, delaiDepartMs: DELAI_DEPART_MS, finMs: FIN_MS, tempsMinTourMs: TEMPS_MIN_TOUR_MS, ...options };
    this._vider();
  }

  _vider() {
    this.etat = "attente"; // "attente" (on rejoint) ou "course"
    this.pilotes = [];     // comptes, dans l'ordre de la grille de départ
    this.departA = null;   // fin du compte à rebours d'attente
    this.t0 = null;        // heure du « partez »
    this.arrivees = [];    // { id, nom, temps }
    this.partis = new Set();
    this.premiere = null;
  }

  estPilote(id) {
    return this.pilotes.some((p) => p.id === id);
  }

  // Un pilote rejoint la salle (sans effet s'il y est déjà). Renvoie true si la salle a changé.
  rejoindre(compte) {
    if (this.etat === "course") throw new ErreurJeu("course_en_cours");
    if (this.estPilote(compte.id)) return false;
    if (this.pilotes.length >= MAX_PILOTES) throw new ErreurJeu("complet");
    this.pilotes.push(compte);
    if (this.pilotes.length >= 2 && this.departA === null) this.departA = this.horloge() + this.o.attenteMs;
    return true;
  }

  // Un pilote s'en va. Renvoie true si la salle a changé.
  quitter(id) {
    if (!this.estPilote(id)) return false;
    if (this.etat === "attente") {
      this.pilotes = this.pilotes.filter((p) => p.id !== id);
      if (this.pilotes.length < 2) this.departA = null;
    } else {
      this.partis.add(id);
    }
    return true;
  }

  // Pilotes encore en piste pendant la course.
  _en_piste() {
    return this.pilotes.filter((p) => !this.partis.has(p.id) && !this.arrivees.some((a) => a.id === p.id));
  }

  // État de la salle pour les pilotes : noms dans l'ordre de la grille, et temps avant le départ (-1 : on attend du monde).
  description() {
    return {
      noms: this.pilotes.map((p) => p.nom),
      depart_dans: this.departA === null ? -1 : Math.max(this.departA - this.horloge(), 0),
    };
  }

  // Un pilote franchit la ligne d'arrivée après ses tours. Renvoie { nom, rang, temps }.
  arrivee(id) {
    if (this.etat !== "course" || !this.estPilote(id) || this.partis.has(id)) throw new ErreurJeu("pas_de_course");
    if (this.arrivees.some((a) => a.id === id)) throw new ErreurJeu("format");
    const maintenant = this.horloge();
    const temps = maintenant - this.t0;
    if (temps < this.o.tours * this.o.tempsMinTourMs) throw new ErreurJeu("trop_tot");
    const pilote = this.pilotes.find((p) => p.id === id);
    this.arrivees.push({ id, nom: pilote.nom, temps });
    if (this.premiere === null) this.premiere = maintenant;
    return { nom: pilote.nom, rang: this.arrivees.length, temps };
  }

  // À appeler souvent : fait avancer la salle. Renvoie des événements :
  //   { type: "depart", pilotes, noms, dans }   le départ est donné ;
  //   { type: "fin", pilotes, classement }       la course est finie, la salle est vidée.
  maj() {
    const maintenant = this.horloge();
    if (this.etat === "attente" && this.departA !== null && maintenant >= this.departA && this.pilotes.length >= 2) {
      this.etat = "course";
      this.departA = null;
      this.t0 = maintenant + this.o.delaiDepartMs;
      return [{ type: "depart", pilotes: [...this.pilotes], noms: this.pilotes.map((p) => p.nom), dans: this.o.delaiDepartMs }];
    }
    if (this.etat === "course") {
      const fini = this._en_piste().length === 0 || (this.premiere !== null && maintenant - this.premiere >= this.o.finMs);
      if (fini) {
        const classement = this.pilotes.map((p) => ({ nom: p.nom, rang: 0, temps: null }));
        this.arrivees.forEach((a, i) => {
          const ligne = classement.find((c) => c.nom === a.nom);
          ligne.rang = i + 1;
          ligne.temps = a.temps;
        });
        classement.sort((a, b) => (a.rang || 99) - (b.rang || 99));
        const pilotes = [...this.pilotes];
        this._vider();
        return [{ type: "fin", pilotes, classement }];
      }
    }
    return [];
  }
}
