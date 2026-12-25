#!/usr/bin/env python3
"""Löscht alle Daten der App: Firestore und alle Konten außer dem Admin.
Die Fern-Einstellungen (Sammlung konfig) bleiben. Ohne --loeschen wird nur gezählt. Es gibt kein Zurück."""
import sys

import firebase_admin
from firebase_admin import auth, firestore

PROJEKT = 'austro-angler-202495bd'
ADMIN = 'snakejoni10@yahoo.com'


def main():
    scharf = '--loeschen' in sys.argv
    firebase_admin.initialize_app(options={'projectId': PROJEKT})
    db = firestore.client()

    admin = auth.get_user_by_email(ADMIN)  # bricht ab, wenn es ihn nicht gibt
    andere = [u.uid for u in auth.list_users().iterate_all() if u.uid != admin.uid]
    # konfig = Schalter, Banner und Korrekturen aus dem Admin-Panel
    sammlungen = [s for s in db.collections() if s.id != 'konfig']

    print(f'Bleibt: {ADMIN} und deine Schalter (konfig)')
    print(f'Konten zu löschen: {len(andere)}')
    for s in sammlungen:
        print(f'  Sammlung {s.id}: {len(list(s.list_documents()))} Einträge')

    if not scharf:
        print('\nProbelauf, nichts gelöscht. Zum Löschen: --loeschen')
        return
    if input('\nZum Bestätigen ALLES LOESCHEN eintippen: ') != 'ALLES LOESCHEN':
        print('Abgebrochen.')
        return

    for s in sammlungen:
        for d in s.list_documents():
            # Profil und Name des Admins bleiben, seine Unterdaten nicht.
            if s.id == 'nutzer' and d.id == admin.uid:
                for unter in d.collections():
                    db.recursive_delete(unter)
                continue
            if s.id == 'namen' and (d.get().to_dict() or {}).get('uid') == admin.uid:
                continue
            db.recursive_delete(d)
        print(f'gelöscht: {s.id}')

    for i in range(0, len(andere), 1000):
        ergebnis = auth.delete_users(andere[i:i + 1000])
        for f in ergebnis.errors:
            print('Fehler beim Konto:', f.reason)
    print('Fertig.')


if __name__ == '__main__':
    main()
