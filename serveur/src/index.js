// Point d'entrée : lit les réglages, ouvre la base (ou la mémoire), lance le serveur et la purge horaire.

import { lireConfig } from "./config.js";
import { StockageMemoire } from "./stockage_memoire.js";
import { StockagePg } from "./stockage_pg.js";
import { Service } from "./service.js";
import { demarrerServeur } from "./serveur.js";

const config = lireConfig();
const stockage = config.urlBase ? new StockagePg(config.urlBase) : new StockageMemoire();
if (!config.urlBase) console.warn("DATABASE_URL absent : stockage en mémoire, rien ne sera conservé.");
if (!config.codeInvitation) console.warn("CODE_INVITATION absent : les inscriptions sont fermées.");
await stockage.initialiser();

const service = new Service(stockage, config);
const serveur = await demarrerServeur({ config, service });
console.log(`Serveur prêt sur le port ${serveur.port}.`);

async function purge() {
  try {
    const noms = await service.purger();
    if (noms.length > 0) console.log(`Comptes inactifs supprimés : ${noms.length}`);
  } catch (erreur) {
    console.error("Échec de la purge :", erreur);
  }
}
await purge();
setInterval(purge, config.purgeMs);

for (const signal of ["SIGINT", "SIGTERM"]) {
  process.on(signal, async () => {
    await serveur.arreter();
    await stockage.fermer();
    process.exit(0);
  });
}
