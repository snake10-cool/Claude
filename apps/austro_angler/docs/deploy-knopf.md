# Deploy-Knopf (Firebase vom Handy aus)

Der Workflow `.github/workflows/deploy.yml` lädt Functions, Firestore-Regeln
und Hosting hoch – ohne PC.

## Einmalig einrichten (geht auch am Handy, Browser auf „Desktop-Version“)

1. **Dienstkonto anlegen:** console.cloud.google.com → Projekt
   `austro-angler-202495bd` → IAM und Verwaltung → Dienstkonten →
   „Dienstkonto erstellen“, Name z. B. `github-deploy`.
2. **Rollen geben** (beim Erstellen oder danach unter IAM):
   - Firebase Admin
   - Cloud Functions Admin
   - Dienstkontonutzer (Service Account User)
   - Artifact Registry Administrator
   - Cloud Build Editor
   - Secret Manager Viewer
3. **Schlüssel erzeugen:** Dienstkonto öffnen → Schlüssel → Schlüssel
   hinzufügen → Neuen Schlüssel → JSON. Die Datei wird heruntergeladen.
4. **In GitHub hinterlegen:** github.com/snake10-cool/Claude → Settings →
   Secrets and variables → Actions → New repository secret
   - Name: `FIREBASE_SERVICE_ACCOUNT`
   - Wert: kompletter Inhalt der JSON-Datei
5. Die JSON-Datei danach am Handy **löschen**. Niemals ins Repo legen.

## Benutzen

GitHub-App oder Browser → Actions → „Austro Angler – Firebase Deploy“ →
**Run workflow** → Branch wählen → bei „Was“ z. B. `alles` → im Feld
Bestätigung `ja` eintippen → Run.

Grüner Haken = hochgeladen. Roter = Log öffnen und mir schicken.

## Sicherheit

- Der Schlüssel liegt nur als verschlüsseltes GitHub-Secret vor.
- Wer Schreibrechte am Repo hat, kann deployen – also niemandem
  Schreibrechte geben, dem du das nicht zutraust.
- Bei Verdacht: in Google Cloud den Schlüssel löschen und neu erzeugen.
