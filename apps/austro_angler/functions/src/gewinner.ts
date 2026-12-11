// Reine Hilfsfunktionen für die Gewinner-E-Mail (ohne Firebase, testbar).

export interface Sieger {
  uid: string;
  name: string;
  platz: number;
  punkte: number;
}

type Ergebnisse = Record<string, { sieger?: unknown; stufe?: unknown; mailGesendet?: unknown }>;

/** Monate, die neu vergeben wurden und noch keine Mail bekommen haben. */
export function neueMonate(vorher: Ergebnisse | undefined, nachher: Ergebnisse | undefined): string[] {
  const alt = vorher ?? {};
  return Object.keys(nachher ?? {})
    .filter((m) => !(m in alt) && nachher![m]?.mailGesendet !== true)
    .sort();
}

export function siegerLesen(roh: unknown): Sieger[] {
  if (!Array.isArray(roh)) return [];
  return roh
    .filter((s) => s && typeof s.uid === "string" && s.uid !== "")
    .map((s) => ({
      uid: s.uid,
      name: typeof s.name === "string" ? s.name : "",
      platz: Number(s.platz) || 0,
      punkte: Number(s.punkte) || 0,
    }));
}

const MONATE = ["Jänner", "Februar", "März", "April", "Mai", "Juni", "Juli",
  "August", "September", "Oktober", "November", "Dezember"];

/** "2026-03" → "März 2026" */
export function monatsName(schluessel: string): string {
  const [j, m] = schluessel.split("-").map(Number);
  return MONATE[(m ?? 0) - 1] ? `${MONATE[m - 1]} ${j}` : schluessel;
}

export function mailText(s: Sieger, monat: string): { betreff: string; text: string } {
  const mn = monatsName(monat);
  const name = s.name.trim() || "Petri Heil";
  return {
    betreff: `🏆 Du hast gewonnen – Monatswertung ${mn}`,
    text:
      `Hallo ${name},\n\n` +
      `gratuliere! Du bist in der Monatswertung ${mn} auf Platz ${s.platz} ` +
      `gelandet (${s.punkte} Punkte).\n\n` +
      `Dein Gewinn ist schon in der App gutgeschrieben. Öffne Austro Angler → ` +
      `Monatswertung, dort siehst du alle Details. Bei einem Sachpreis gibst du ` +
      `dort auch deine Versandadresse an.\n\n` +
      `Petri Heil!\nDein Austro-Angler-Team\n\n` +
      `Du bekommst diese E-Mail, weil du an der Monatswertung teilgenommen hast.`,
  };
}
