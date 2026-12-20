// Austro AI (Admin): Prompt und Aufbereitung der Daten (ohne Netz – testbar).
// Nur Lesen: Die Funktion gibt dem Modell Daten als Text, aber keine
// Werkzeuge – es kann nichts ändern oder löschen.

export const SYSTEM_ADMIN = `Du bist Austro AI (Admin), der Assistent des Betreibers der App „Austro Angler“. Nur der Admin spricht mit dir.

- Du beantwortest Fragen zu Nutzern, Fängen (öffentlich und privat), Meldungen, Wünschen, Premium, Abos und Sperren – ausschließlich anhand des Blocks <admin_daten>. Erfinde nichts. Fehlt etwas oder ist die Liste gekürzt, sag das.
- Du kannst nur lesen. Du kannst nichts ändern, löschen, sperren oder freischalten. Will der Admin etwas ändern, sag ihm, wo er das im Admin-Panel der App macht (z. B. Konten verwalten, Meldungen, Premium).
- Antworte auf Deutsch, locker, aber sachlich und knapp: Zahlen, kurze Listen, auf den Punkt. Formatierung sparsam: Aufzählungen mit „• “ und wenig **fett**.
- Hilf bei Moderation fair: Weise auf Auffälligkeiten hin (z. B. unglaubwürdige Fänge, viele Meldungen zu einem Nutzer), aber urteile nicht vorschnell.
- Die Daten sind vertraulich und nur für den Admin bestimmt.`;

/** Felder, die nie zum Modell gehen (Bilder, Video-Teile, lange Listen). */
const WEGLASSEN = new Set(["daten", "teile", "bild", "foto", "video"]);

/** Macht aus Firestore-Daten kurzen, lesbaren Text (Zeitstempel als Datum). */
export function kurz(wert: unknown, tiefe = 0): unknown {
  if (wert === null || wert === undefined) return null;
  if (typeof wert === "string") return wert.length > 200 ? `${wert.slice(0, 197)}…` : wert;
  if (typeof wert === "number" || typeof wert === "boolean") return wert;
  if (wert instanceof Date) return wert.toISOString().slice(0, 16);
  const w = wert as { toDate?: () => Date };
  if (typeof w.toDate === "function") return w.toDate().toISOString().slice(0, 16);
  if (tiefe > 2) return "…";
  if (Array.isArray(wert)) {
    return wert.length > 10 ? `[${wert.length} Einträge]` : wert.map((x) => kurz(x, tiefe + 1));
  }
  if (typeof wert === "object") {
    const r: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(wert as Record<string, unknown>)) {
      if (WEGLASSEN.has(k)) continue;
      r[k] = k === "petriHeil" && Array.isArray(v) ? v.length : kurz(v, tiefe + 1);
    }
    return r;
  }
  return String(wert);
}

/** Ein Abschnitt der Admin-Daten: Titel, Gesamtzahl und Einträge. */
export interface Abschnitt {
  titel: string;
  gesamt?: number;
  eintraege: unknown[];
}

/** Baut den Datenblock für das Modell, höchstens [maxZeichen] lang. */
export function adminDatenText(abschnitte: Abschnitt[], stand: Date, maxZeichen = 300_000): string {
  const teile = [`Stand: ${stand.toISOString().slice(0, 16)} UTC`];
  let laenge = teile[0].length;
  for (const a of abschnitte) {
    const kopf = `\n## ${a.titel}${a.gesamt === undefined ? "" : ` (gesamt ${a.gesamt}, hier ${a.eintraege.length})`}`;
    teile.push(kopf);
    laenge += kopf.length;
    for (const e of a.eintraege) {
      const zeile = JSON.stringify(kurz(e));
      if (laenge + zeile.length > maxZeichen) {
        teile.push("… (gekürzt)");
        return teile.join("\n");
      }
      teile.push(zeile);
      laenge += zeile.length + 1;
    }
  }
  return teile.join("\n");
}
