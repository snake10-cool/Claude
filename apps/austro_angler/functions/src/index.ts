// Firebase Cloud Function „petri“: Austro AI – KI-Angelguide (Chat) und
// Foto-Fischerkennung mit Claude über Google Cloud Vertex AI. Die App ruft sie
// mit dem Firebase-ID-Token des Nutzers auf. Abgerechnet wird über das
// Google-Cloud-Projekt; ein Anthropic-Schlüssel ist nicht nötig.
// Einrichtung und Kosten: siehe functions/README.md.
import Anthropic from "@anthropic-ai/sdk";
import { AnthropicVertex } from "@anthropic-ai/vertex-sdk";
import { initializeApp } from "firebase-admin/app";
import { DecodedIdToken, getAuth } from "firebase-admin/auth";
import { FieldValue, Timestamp, getFirestore } from "firebase-admin/firestore";
import { logger } from "firebase-functions";
import { defineInt, defineSecret, defineString, projectID } from "firebase-functions/params";
import { onRequest } from "firebase-functions/v2/https";

import { Abschnitt, SYSTEM_ADMIN, adminDatenText } from "./admin_ki";
import {
  Eingabefehler,
  FOTO_SCHEMA,
  OeffentlicherFang,
  SYSTEM_CHAT,
  SYSTEM_FOTO,
  chatPruefen,
  fotoAntwortPruefen,
  fotoPruefen,
  oeffentlicheFaengeText,
  tagSchluessel,
} from "./petri";

/** Modell – in .env änderbar (KI_MODELL=...), ohne Code anzufassen. */
const KI_MODELL = defineString("KI_MODELL", { default: "claude-haiku-5-5" });
/**
 * Vertex-AI-Region für Claude: "eu" (Multi-Region, Daten bleiben in der EU),
 * "global" oder "us".
 */
const KI_REGION = defineString("KI_REGION", { default: "eu" });
/** KI-Anfragen pro Nutzer und Tag. */
const KI_LIMIT_TAG = defineInt("KI_LIMIT_TAG", { default: 20 });
/** KI-Anfragen aller Nutzer zusammen pro Tag – Kostenbremse. */
const KI_LIMIT_GESAMT = defineInt("KI_LIMIT_GESAMT", { default: 1000 });

initializeApp();

/** Dokument mit dem Zähler aller Nutzer zusammen (keine echte uid). */
const GESAMT = "_gesamt";

let vertex: AnthropicVertex | undefined;

/**
 * Claude über Vertex AI. Anmeldung mit dem Dienstkonto der Function
 * (Application Default Credentials) – kein API-Schlüssel.
 */
function claude(): AnthropicVertex {
  vertex ??= new AnthropicVertex({
    projectId: projectID.value(),
    region: KI_REGION.value(),
    maxRetries: 2,
    timeout: 100_000,
  });
  return vertex;
}

/**
 * Zählt eine Anfrage für den Nutzer und für alle zusammen. Gibt die restlichen
 * Anfragen des Nutzers für heute zurück, oder "nutzer" / "gesamt", wenn ein
 * Limit erreicht ist.
 */
async function zaehlen(
  uid: string,
  limit: number,
  limitGesamt: number,
): Promise<number | "nutzer" | "gesamt"> {
  const db = getFirestore();
  const ref = db.collection("ki_nutzung").doc(uid);
  const gesamtRef = db.collection("ki_nutzung").doc(GESAMT);
  const tag = tagSchluessel(new Date());
  return db.runTransaction(async (t) => {
    const [d, g] = (await t.getAll(ref, gesamtRef)).map((s) => s.data());
    const bisher = d && d["tag"] === tag ? Number(d["anzahl"]) || 0 : 0;
    const alle = g && g["tag"] === tag ? Number(g["anzahl"]) || 0 : 0;
    if (bisher >= limit) return "nutzer";
    if (alle >= limitGesamt) return "gesamt";
    t.set(ref, { tag, anzahl: bisher + 1, zuletzt: FieldValue.serverTimestamp() });
    t.set(gesamtRef, { tag, anzahl: alle + 1 });
    return limit - bisher - 1;
  });
}

/** Gibt eine Anfrage zurück, wenn die KI nicht antworten konnte. */
async function zurueckgeben(uid: string): Promise<void> {
  const db = getFirestore();
  try {
    const batch = db.batch();
    batch.update(db.collection("ki_nutzung").doc(uid), { anzahl: FieldValue.increment(-1) });
    batch.update(db.collection("ki_nutzung").doc(GESAMT), { anzahl: FieldValue.increment(-1) });
    await batch.commit();
  } catch (e) {
    logger.warn("Zurückgeben fehlgeschlagen", e);
  }
}

/** Liest die Antwort nach Blocktyp – Haiku 5.5 kann mit Denk-Blöcken beginnen. */
function textAus(antwort: Anthropic.Message): string {
  return antwort.content
    .map((b) => (b.type === "text" ? b.text : ""))
    .join("")
    .trim();
}

/** Macht aus dem Chat-Verlauf der App Claude-Nachrichten. */
function nachrichten(
  verlauf: { rolle: "nutzer" | "petri"; text: string }[],
  daten: string,
): Anthropic.MessageParam[] {
  return verlauf.map((n, i) => ({
    role: n.rolle === "nutzer" ? "user" : "assistant",
    // Die Daten stehen vor der ersten Frage und bleiben im ganzen Chat gleich –
    // so kann der Anfang des Gesprächs im Cache bleiben.
    content:
      i === 0 && daten
        ? [
            { type: "text", text: daten },
            { type: "text", text: n.text },
          ]
        : n.text,
  }));
}

/** Öffentliche Fänge im Bundesland – 10 Minuten zwischengespeichert. */
const TAGE_OEFFENTLICH = 30;
const oeffentlichCache = new Map<string, { bis: number; text: Promise<string> }>();

function oeffentlicheFaenge(bundesland: string): Promise<string> {
  if (!bundesland) return Promise.resolve("");
  const jetzt = Date.now();
  const c = oeffentlichCache.get(bundesland);
  if (c && c.bis > jetzt) return c.text;
  const text = (async () => {
    // Nur nach Datum sortieren (Einzelfeld-Index); das Bundesland filtern wir hier.
    const seit = Timestamp.fromMillis(jetzt - TAGE_OEFFENTLICH * 86_400_000);
    const s = await getFirestore()
      .collection("faenge")
      .where("datum", ">=", seit)
      .orderBy("datum", "desc")
      .limit(1500)
      .get();
    const faenge: OeffentlicherFang[] = s.docs
      .map((d) => d.data())
      .filter((d) => d["bundesland"] === bundesland)
      .map((d) => ({
        uid: String(d["uid"] ?? ""),
        fischId: String(d["fischId"] ?? ""),
        laengeCm: typeof d["laengeCm"] === "number" ? d["laengeCm"] : null,
        koeder: String(d["koeder"] ?? ""),
        gewaesser: String(d["gewaesser"] ?? ""),
        datum: (d["datum"] as Timestamp | undefined)?.toDate() ?? new Date(0),
      }));
    return oeffentlicheFaengeText(faenge, bundesland, TAGE_OEFFENTLICH);
  })().catch((e) => {
    logger.warn("Öffentliche Fänge nicht lesbar", e);
    oeffentlichCache.delete(bundesland);
    return "";
  });
  oeffentlichCache.set(bundesland, { bis: jetzt + 10 * 60_000, text });
  return text;
}

async function chat(client: AnthropicVertex, modell: string, body: unknown): Promise<object> {
  const { verlauf, kontext, bundesland } = chatPruefen(body);
  const oeffentlich = await oeffentlicheFaenge(bundesland);
  const daten = [
    kontext ? `<app_daten>\n${kontext}\n</app_daten>` : "",
    oeffentlich ? `<oeffentliche_faenge>\n${oeffentlich}\n</oeffentliche_faenge>` : "",
  ]
    .filter(Boolean)
    .join("\n\n");
  const antwort = await client.messages.create({
    model: modell,
    max_tokens: 4000,
    system: SYSTEM_CHAT,
    messages: nachrichten(verlauf, daten),
    output_config: { effort: "low" },
    cache_control: { type: "ephemeral" },
  });
  // Ablehnung durch die Sicherheitsfilter: Haiku 5.5 hat keinen Fallback.
  if (antwort.stop_reason === "refusal") {
    logger.info("KI hat abgelehnt", { kategorie: antwort.stop_details?.category ?? null });
    return { antwort: "Dazu kann ich dir leider nichts sagen. Frag mich gern etwas anderes rund ums Angeln – Petri Heil!" };
  }
  const text = textAus(antwort);
  if (!text) throw new Error(`Leere Antwort (${antwort.stop_reason})`);
  return { antwort: text };
}

async function foto(client: AnthropicVertex, modell: string, body: unknown): Promise<object> {
  const { bild, typ } = fotoPruefen(body);
  const antwort = await client.messages.create({
    model: modell,
    max_tokens: 4000,
    system: [{ type: "text", text: SYSTEM_FOTO, cache_control: { type: "ephemeral" } }],
    messages: [
      {
        role: "user",
        content: [
          { type: "image", source: { type: "base64", media_type: typ, data: bild } },
          { type: "text", text: "Welche Fischart ist auf dem Foto?" },
        ],
      },
    ],
    output_config: {
      effort: "medium",
      format: { type: "json_schema", schema: FOTO_SCHEMA as unknown as Record<string, unknown> },
    },
  });
  if (antwort.stop_reason === "refusal") {
    logger.info("KI hat abgelehnt", { kategorie: antwort.stop_details?.category ?? null });
    return { ergebnis: fotoAntwortPruefen({ erkannt: false }) };
  }
  let roh: unknown;
  try {
    roh = JSON.parse(textAus(antwort));
  } catch {
    throw new Error(`Foto-Antwort ist kein JSON (${antwort.stop_reason})`);
  }
  return { ergebnis: fotoAntwortPruefen(roh) };
}

/** Beantwortet einen Fehler beim Aufruf von Claude. */
function kiFehler(e: unknown, res: { status(code: number): { json(body: unknown): unknown } }): void {
  if (
    e instanceof Anthropic.AuthenticationError ||
    e instanceof Anthropic.PermissionDeniedError ||
    e instanceof Anthropic.NotFoundError
  ) {
    // Vertex AI API aus, Modell im Model Garden nicht aktiviert oder dem
    // Dienstkonto fehlt die Rolle „Vertex AI User“.
    logger.error("Vertex AI nicht eingerichtet", e);
    res.status(503).json({ fehler: "nicht eingerichtet" });
  } else if (e instanceof Anthropic.RateLimitError) {
    res.status(503).json({ fehler: "ausgelastet" });
  } else if (e instanceof Anthropic.APIError && (e.status ?? 0) >= 500) {
    res.status(503).json({ fehler: "ausgelastet" });
  } else {
    logger.error("KI-Fehler", e);
    res.status(502).json({ fehler: "ki" });
  }
}

/** Firebase-ID-Token aus dem Authorization-Header prüfen. */
async function tokenPruefen(header: string | undefined): Promise<DecodedIdToken | null> {
  const token = (header ?? "").replace(/^Bearer\s+/i, "");
  try {
    return await getAuth().verifyIdToken(token);
  } catch {
    return null;
  }
}

export const petri = onRequest(
  {
    region: "europe-west3",
    timeoutSeconds: 120,
    memory: "512MiB",
    maxInstances: 5,
  },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ fehler: "nur POST" });
      return;
    }
    const t = await tokenPruefen(req.get("Authorization"));
    if (t === null) {
      res.status(401).json({ fehler: "anmelden" });
      return;
    }
    const uid = t.uid;

    const modus = (req.body ?? {})["modus"];
    const ablauf = modus === "chat" ? chat : modus === "foto" ? foto : null;
    if (ablauf === null) {
      res.status(400).json({ fehler: "modus" });
      return;
    }
    // Eingaben vor dem Zählen prüfen, damit Fehler kein Kontingent kosten.
    try {
      if (modus === "chat") chatPruefen(req.body);
      else fotoPruefen(req.body);
    } catch (e) {
      if (e instanceof Eingabefehler) {
        res.status(400).json({ fehler: e.message });
        return;
      }
      throw e;
    }

    const rest = await zaehlen(uid, KI_LIMIT_TAG.value(), KI_LIMIT_GESAMT.value());
    if (rest === "nutzer") {
      res.status(429).json({ fehler: "limit", rest: 0 });
      return;
    }
    if (rest === "gesamt") {
      logger.warn("Tageslimit aller Nutzer erreicht");
      res.status(503).json({ fehler: "ausgelastet" });
      return;
    }

    try {
      const ergebnis = await ablauf(claude(), KI_MODELL.value(), req.body);
      res.json({ ...ergebnis, rest });
    } catch (e) {
      await zurueckgeben(uid);
      kiFehler(e, res);
    }
  },
);

// ---------------------------------------------------------------------------
// Gewinner-E-Mail: Wenn der Admin einen Monat vergibt (konfig/gewinne →
// ergebnisse.<monat>), bekommt jeder Sieger eine E-Mail an die Adresse seines
// Kontos. Versand per SMTP; das Passwort liegt nur im Secret Manager.
// Einrichtung: siehe functions/README.md.
// ---------------------------------------------------------------------------
import { onDocumentWritten } from "firebase-functions/v2/firestore";
import nodemailer from "nodemailer";

import { mailText, neueMonate, siegerLesen } from "./gewinner";

const SMTP_PASSWORT = defineSecret("SMTP_PASSWORT");
/** Absender-Adresse und Login, z. B. das App-Postfach (in .env: MAIL_ABSENDER=...). */
const MAIL_ABSENDER = defineString("MAIL_ABSENDER");
const SMTP_HOST = defineString("SMTP_HOST", { default: "mail.gmx.net" });
const SMTP_PORT = defineInt("SMTP_PORT", { default: 587 });

export const gewinnerMail = onDocumentWritten(
  {
    document: "konfig/gewinne",
    region: "europe-west3",
    secrets: [SMTP_PASSWORT],
    maxInstances: 1,
  },
  async (event) => {
    const vorher = event.data?.before.data()?.ergebnisse;
    const nachher = event.data?.after.data()?.ergebnisse;
    const monate = neueMonate(vorher, nachher);
    if (monate.length === 0) return;

    const transport = nodemailer.createTransport({
      host: SMTP_HOST.value(),
      port: SMTP_PORT.value(),
      secure: SMTP_PORT.value() === 465,
      auth: { user: MAIL_ABSENDER.value(), pass: SMTP_PASSWORT.value() },
    });

    for (const monat of monate) {
      let gesendet = 0;
      for (const s of siegerLesen(nachher[monat]?.sieger)) {
        try {
          const email = (await getAuth().getUser(s.uid)).email;
          if (!email) continue;
          const { betreff, text } = mailText(s, monat);
          await transport.sendMail({
            from: `Austro Angler <${MAIL_ABSENDER.value()}>`,
            to: email,
            subject: betreff,
            text,
          });
          gesendet++;
        } catch (e) {
          logger.warn("Gewinner-Mail fehlgeschlagen", { monat, uid: s.uid, fehler: String(e) });
        }
      }
      // Merken, damit spätere Änderungen am Dokument keine zweite Mail auslösen.
      await event.data!.after.ref.set(
        { ergebnisse: { [monat]: { mailGesendet: true, mailAnzahl: gesendet } } },
        { merge: true },
      );
      logger.info("Gewinner-Mails verschickt", { monat, gesendet });
    }
  },
);

// ── Konten verwalten (nur Admin) ──
// POST {aktion: 'liste'} → alle Konten mit E-Mail und letzter Anmeldung.
// POST {aktion: 'loeschen', uid} → Konto mit allen Daten endgültig löschen.

const ADMIN_EMAIL = "snakejoni10@yahoo.com";

/** Nur das Konto mit der Admin-E-Mail, und nur bestätigt. */
function istAdmin(t: DecodedIdToken): boolean {
  return t.email?.toLowerCase() === ADMIN_EMAIL && t.email_verified === true;
}

export const kontoAdmin = onRequest(
  { region: "europe-west3", timeoutSeconds: 300, memory: "512MiB", maxInstances: 2 },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ fehler: "nur POST" });
      return;
    }
    const t = await tokenPruefen(req.get("Authorization"));
    if (t === null) {
      res.status(401).json({ fehler: "anmelden" });
      return;
    }
    if (!istAdmin(t)) {
      res.status(403).json({ fehler: "nur Admin" });
      return;
    }
    const db = getFirestore();
    const aktion = (req.body ?? {})["aktion"];

    if (aktion === "liste") {
      const konten: Record<string, unknown>[] = [];
      let seite: string | undefined;
      do {
        const r = await getAuth().listUsers(1000, seite);
        for (const u of r.users) {
          konten.push({
            uid: u.uid,
            email: u.email ?? null,
            erstellt: u.metadata.creationTime
              ? new Date(u.metadata.creationTime).toISOString() : null,
            letzteAnmeldung: u.metadata.lastSignInTime
              ? new Date(u.metadata.lastSignInTime).toISOString() : null,
          });
        }
        seite = r.pageToken;
      } while (seite && konten.length < 20000);
      const profile = await db.collection("nutzer").get();
      const p = new Map(profile.docs.map((d) => [d.id, d.data()]));
      for (const k of konten) {
        const d = p.get(k.uid as string);
        k.name = (d?.name as string) ?? "";
        k.verein = (d?.verein as string) ?? "";
      }
      res.json({ konten });
      return;
    }

    if (aktion === "loeschen") {
      const uid = (req.body ?? {})["uid"];
      if (typeof uid !== "string" || uid.length < 5 || uid.length > 128) {
        res.status(400).json({ fehler: "uid" });
        return;
      }
      const nutzer = await db.doc(`nutzer/${uid}`).get();
      const name = nutzer.data()?.name;
      const faenge = await db.collection("faenge").where("uid", "==", uid).get();
      for (const f of faenge.docs) {
        await db.recursiveDelete(f.ref);
        await db.doc(`fotos/${f.id}`).delete().catch(() => undefined);
        await db.recursiveDelete(db.doc(`videos/${f.id}`)).catch(() => undefined);
      }
      await db.recursiveDelete(db.doc(`nutzer/${uid}`));
      if (typeof name === "string" && name) {
        await db.doc(`namen/${name}`).delete().catch(() => undefined);
      }
      for (const z of await db.collection("rangliste").listDocuments()) {
        await z.collection("eintraege").doc(uid).delete().catch(() => undefined);
      }
      for (const pfad of [`premium/${uid}`, `gesperrt/${uid}`]) {
        await db.doc(pfad).delete().catch(() => undefined);
      }
      await getAuth().deleteUser(uid).catch((e) => {
        if (e?.code !== "auth/user-not-found") throw e;
      });
      logger.info("Konto gelöscht", { uid, faenge: faenge.size });
      res.json({ ok: true, faenge: faenge.size });
      return;
    }

    res.status(400).json({ fehler: "aktion" });
  },
);

// ── Austro AI (Admin) ──
// POST {verlauf: [...]} → Antwort auf Fragen des Admins zu allen Daten der App.
// Nur Lesen: Die Funktion liest mit dem Admin SDK und gibt dem Modell die Daten
// als Text – ohne Werkzeuge, es kann also nichts ändern.

/** Admin-Daten – 5 Minuten zwischengespeichert, damit Folgefragen schnell sind. */
let adminCache: { bis: number; text: Promise<string> } | undefined;

function adminDaten(): Promise<string> {
  const jetzt = Date.now();
  if (adminCache && adminCache.bis > jetzt) return adminCache.text;
  const text = adminDatenLesen().catch((e) => {
    adminCache = undefined;
    throw e;
  });
  adminCache = { bis: jetzt + 5 * 60_000, text };
  return text;
}

async function adminDatenLesen(): Promise<string> {
  const db = getFirestore();
  const mitId = (s: FirebaseFirestore.QuerySnapshot) => s.docs.map((d) => ({ id: d.id, ...d.data() }));
  const anzahl = async (q: FirebaseFirestore.Query) => (await q.count().get()).data().count;

  const konten: { uid: string; email: string | null; erstellt: string | null; letzteAnmeldung: string | null; deaktiviert: boolean }[] = [];
  let seite: string | undefined;
  do {
    const r = await getAuth().listUsers(1000, seite);
    for (const u of r.users) {
      konten.push({
        uid: u.uid,
        email: u.email ?? null,
        erstellt: u.metadata.creationTime ? new Date(u.metadata.creationTime).toISOString().slice(0, 10) : null,
        letzteAnmeldung: u.metadata.lastSignInTime ? new Date(u.metadata.lastSignInTime).toISOString().slice(0, 10) : null,
        deaktiviert: u.disabled,
      });
    }
    seite = r.pageToken;
  } while (seite && konten.length < 5000);

  const [profile, premium, abo, gesperrt, meldungen, umwelt, wuensche, oeffentlich, privat, nutzung] = await Promise.all([
    db.collection("nutzer").limit(5000).get(),
    db.collection("premium").get(),
    db.collection("abo").get(),
    db.collection("gesperrt").get(),
    db.collection("meldungen").orderBy("erstellt", "desc").limit(100).get(),
    db.collection("umwelt_meldungen").limit(50).get(),
    db.collection("wuensche").orderBy("erstellt", "desc").limit(50).get(),
    db.collection("faenge").orderBy("datum", "desc").limit(300).get(),
    db.collectionGroup("privat").limit(3000).get(),
    db.collection("ki_nutzung").doc(GESAMT).get(),
  ]);
  const [faengeGesamt, meldungenGesamt] = await Promise.all([
    anzahl(db.collection("faenge")),
    anzahl(db.collection("meldungen")),
  ]);

  // Name und Zähler je Nutzer, damit Fänge und Meldungen lesbar sind.
  const name = new Map(profile.docs.map((d) => [d.id, String(d.data()["name"] ?? "")]));
  const oeffentlichJe = new Map<string, number>();
  for (const d of (await db.collection("faenge").select("uid").get()).docs) {
    const u = String(d.data()["uid"] ?? "");
    oeffentlichJe.set(u, (oeffentlichJe.get(u) ?? 0) + 1);
  }
  const privatJe = new Map<string, number>();
  for (const d of privat.docs) {
    const u = d.ref.parent.parent?.id ?? "";
    privatJe.set(u, (privatJe.get(u) ?? 0) + 1);
  }
  const p = new Map(profile.docs.map((d) => [d.id, d.data()]));
  const premiumIds = new Set(premium.docs.map((d) => d.id));
  const gesperrtIds = new Set(gesperrt.docs.map((d) => d.id));
  const aboIds = new Map(abo.docs.map((d) => [d.id, d.data()["produkt"]]));

  const nutzer = konten
    .sort((a, b) => (b.erstellt ?? "").localeCompare(a.erstellt ?? ""))
    .map((k) => {
      const d = p.get(k.uid) ?? {};
      return {
        ...k,
        name: d["name"] ?? "",
        verein: d["verein"] ?? "",
        bundesland: d["bundesland"] ?? "",
        premium: premiumIds.has(k.uid) || undefined,
        abo: aboIds.get(k.uid),
        gesperrt: gesperrtIds.has(k.uid) || undefined,
        faengeOeffentlich: oeffentlichJe.get(k.uid) ?? 0,
        faengePrivat: privatJe.get(k.uid) ?? 0,
      };
    });
  const mitName = (e: Record<string, unknown>, uid: unknown) => ({ ...e, nutzer: name.get(String(uid ?? "")) ?? "" });
  const zeit = (d: FirebaseFirestore.DocumentData) => (d["datum"] as Timestamp | undefined)?.toMillis?.() ?? 0;
  const privatListe = [...privat.docs]
    .sort((a, b) => zeit(b.data()) - zeit(a.data()))
    .slice(0, 200)
    .map((d) => mitName({ id: d.id, uid: d.ref.parent.parent?.id ?? "", ...d.data() }, d.ref.parent.parent?.id));

  const abschnitte: Abschnitt[] = [
    {
      titel: "Übersicht",
      eintraege: [
        {
          konten: konten.length,
          profile: profile.size,
          faengeOeffentlich: faengeGesamt,
          faengePrivat: privat.size,
          premium: premium.size,
          abos: abo.size,
          gesperrt: gesperrt.size,
          meldungen: meldungenGesamt,
          kiAnfragenHeute: nutzung.data()?.["tag"] === tagSchluessel(new Date()) ? nutzung.data()?.["anzahl"] : 0,
        },
      ],
    },
    { titel: "Meldungen (neueste zuerst)", gesamt: meldungenGesamt, eintraege: mitId(meldungen).map((e) => mitName(e, (e as Record<string, unknown>)["uid"])) },
    { titel: "Umwelt-Meldungen", eintraege: mitId(umwelt) },
    { titel: "Gesperrte Konten", eintraege: mitId(gesperrt).map((e) => mitName(e, e.id)) },
    { titel: "Premium (vom Admin vergeben)", eintraege: mitId(premium).map((e) => mitName(e, e.id)) },
    { titel: "Abos über Google Play", eintraege: mitId(abo).map((e) => mitName(e, e.id)) },
    { titel: "Wünsche (neueste zuerst)", eintraege: mitId(wuensche) },
    { titel: "Nutzer (neueste zuerst)", gesamt: konten.length, eintraege: nutzer },
    { titel: "Öffentliche Fänge (neueste zuerst)", gesamt: faengeGesamt, eintraege: mitId(oeffentlich).map((e) => mitName(e, (e as Record<string, unknown>)["uid"])) },
    { titel: "Private Fänge (neueste zuerst)", gesamt: privat.size, eintraege: privatListe },
  ];
  return adminDatenText(abschnitte, new Date());
}

export const austroAiAdmin = onRequest(
  { region: "europe-west3", timeoutSeconds: 180, memory: "1GiB", maxInstances: 1 },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ fehler: "nur POST" });
      return;
    }
    const t = await tokenPruefen(req.get("Authorization"));
    if (t === null) {
      res.status(401).json({ fehler: "anmelden" });
      return;
    }
    if (!istAdmin(t)) {
      res.status(403).json({ fehler: "nur Admin" });
      return;
    }
    let verlauf;
    try {
      verlauf = chatPruefen(req.body).verlauf;
    } catch (e) {
      if (e instanceof Eingabefehler) {
        res.status(400).json({ fehler: e.message });
        return;
      }
      throw e;
    }
    try {
      const daten = await adminDaten();
      const antwort = await claude().messages.create({
        model: KI_MODELL.value(),
        max_tokens: 8000,
        system: SYSTEM_ADMIN,
        messages: nachrichten(verlauf, `<admin_daten>\n${daten}\n</admin_daten>`),
        output_config: { effort: "medium" },
        cache_control: { type: "ephemeral" },
      });
      if (antwort.stop_reason === "refusal") {
        logger.info("KI hat abgelehnt (Admin)", { kategorie: antwort.stop_details?.category ?? null });
        res.json({ antwort: "Dazu kann ich leider nichts sagen. Frag bitte anders." });
        return;
      }
      const text = textAus(antwort);
      if (!text) throw new Error(`Leere Antwort (${antwort.stop_reason})`);
      res.json({ antwort: text });
    } catch (e) {
      kiFehler(e, res);
    }
  },
);
