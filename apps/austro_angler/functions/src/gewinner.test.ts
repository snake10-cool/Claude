import assert from "node:assert/strict";
import { test } from "node:test";

import { mailText, monatsName, neueMonate, siegerLesen } from "./gewinner";

test("Nur neu vergebene Monate ohne Mail", () => {
  assert.deepEqual(neueMonate({ "2026-01": {} }, { "2026-01": {}, "2026-02": {} }), ["2026-02"]);
  assert.deepEqual(neueMonate(undefined, { "2026-03": { mailGesendet: true } }), []);
  assert.deepEqual(neueMonate({}, undefined), []);
});

test("Sieger lesen ignoriert Müll", () => {
  const s = siegerLesen([{ uid: "a", name: "Max", platz: 1, punkte: 90 }, { name: "x" }, null]);
  assert.equal(s.length, 1);
  assert.equal(s[0].platz, 1);
  assert.deepEqual(siegerLesen("kaputt"), []);
});

test("Mailtext", () => {
  assert.equal(monatsName("2026-03"), "März 2026");
  const m = mailText({ uid: "a", name: "Max", platz: 2, punkte: 80 }, "2026-01");
  assert.match(m.betreff, /Jänner 2026/);
  assert.match(m.text, /Platz 2/);
});
