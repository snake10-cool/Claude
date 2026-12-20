// Tests ohne Netz: Admin-Daten für Austro AI (Admin).
import assert from "node:assert/strict";
import { test } from "node:test";

import { SYSTEM_ADMIN, adminDatenText, kurz } from "./admin_ki";

test("Admin-Daten: Zeitstempel, Bilder weg, lange Texte gekürzt", () => {
  const ts = { toDate: () => new Date("2026-12-01T10:30:00Z") };
  const r = kurz({ datum: ts, daten: "BASE64…", petriHeil: ["a", "b"], notiz: "x".repeat(300) }) as Record<string, unknown>;
  assert.equal(r["datum"], "2026-12-01T10:30");
  assert.equal(r["daten"], undefined);
  assert.equal(r["petriHeil"], 2);
  assert.equal((r["notiz"] as string).length, 198);
});

test("Admin-Daten: Abschnitte und Kürzung", () => {
  const t = adminDatenText(
    [
      { titel: "Meldungen", gesamt: 3, eintraege: [{ text: "Spam" }] },
      { titel: "Nutzer", eintraege: Array.from({ length: 100 }, (_, i) => ({ name: `n${i}` })) },
    ],
    new Date("2026-12-20T08:00:00Z"),
    300,
  );
  assert.match(t, /## Meldungen \(gesamt 3, hier 1\)/);
  assert.match(t, /\{"text":"Spam"\}/);
  assert.match(t, /… \(gekürzt\)$/);
  assert.ok(t.length < 400);
  assert.match(SYSTEM_ADMIN, /nur lesen/);
});
