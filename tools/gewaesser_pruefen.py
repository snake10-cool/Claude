"""Prüft die recherchierten Gewässer und schreibt assets/daten/geprueft.json.

Aufruf (im Repo): python3 tools/gewaesser_pruefen.py

Quellen:
  tools/quellen/geprueft/<paket>.json   Recherche (Regeln: ANLEITUNG.md)
  tools/quellen/geprueft/geometrie.json Zwischenspeicher der OSM-Geometrien

Ein Gewässer kommt nur in die App-Datei (grünes Häkchen), wenn
  * Lizenzstelle, Fischarten, Quelle und Ortsbeleg vorhanden sind und
  * der Punkt in der OSM-Wasserfläche bzw. auf der Flusslinie liegt und
    OSM dort denselben Namen und denselben Bezirk nennt.
"""
import gzip
import json
import math
import re
import time
import urllib.parse
import urllib.request
from pathlib import Path

from shapely.geometry import Point, shape

REPO = Path(__file__).resolve().parent.parent
APP = REPO / 'apps' / 'austro_angler'
ORDNER = REPO / 'tools' / 'quellen' / 'geprueft'
SPEICHER = ORDNER / 'geometrie.json'
ZIEL = APP / 'assets' / 'daten' / 'geprueft.json'
NOMINATIM = 'https://nominatim.openstreetmap.org/lookup?'


def geometrien(ids):
    """OSM-Geometrien holen: 20 pro Anfrage, mit Pause."""
    da = json.loads(SPEICHER.read_text()) if SPEICHER.exists() else {}
    fehlt = [i for i in ids if i not in da]
    for n in range(0, len(fehlt), 20):
        teil = fehlt[n:n + 20]
        url = NOMINATIM + urllib.parse.urlencode({
            'osm_ids': ','.join(i.upper() for i in teil),
            'format': 'jsonv2', 'polygon_geojson': 1,
            'polygon_threshold': 0.00005, 'accept-language': 'de'})
        frage = urllib.request.Request(url, headers={'User-Agent': 'gewaesser-check'})
        with urllib.request.urlopen(frage, timeout=60) as a:
            for x in json.load(a):
                da[x['osm_type'][0] + str(x['osm_id'])] = {
                    'name': x.get('name', ''), 'ort': x.get('display_name', ''),
                    'geojson': x['geojson']}
        for i in teil:
            da.setdefault(i, None)  # OSM kennt den Eintrag dort nicht
        SPEICHER.write_text(json.dumps(da, ensure_ascii=False))
        time.sleep(5)
    return da


def lage(geo, lat, lon):
    """Geprüfter Punkt auf dem Wasser oder None, dazu Versatz in Metern."""
    g = shape(geo['geojson'])
    if not g.is_valid:
        g = g.buffer(0)
    p = Point(lon, lat)
    if g.geom_type in ('Polygon', 'MultiPolygon'):
        neu = p if g.contains(p) else g.representative_point()
    elif g.geom_type in ('LineString', 'MultiLineString'):
        neu = g.interpolate(g.project(p))
    else:
        return None, None
    m = math.hypot((neu.y - lat) * 111320,
                   (neu.x - lon) * 111320 * math.cos(math.radians(lat)))
    return (round(neu.y, 5), round(neu.x, 5)), m


def teil_merken(teil, e, osm, fische):
    """Belegte Angaben offener Einträge sammeln (nur mit gelesener Seite)."""
    i = f"{e.get('osm_id')}|{e.get('bezirk')}"
    if i not in osm or not str(e.get('url', '')).startswith('http'):
        return
    neu = dict(e)
    neu['fischarten'] = [f for f in e.get('fischarten') or [] if f in fische]
    neu['preise'] = [p for p in e.get('preise') or []
                     if isinstance(p.get('euro'), (int, float))
                     and 0 < p['euro'] < 5000 and p.get('art')]
    if not any(neu.get(k) for k in ('fischarten', 'preise', 'kartenverkauf')):
        return
    alt = teil.setdefault(i, neu)
    for k, v in neu.items():
        if v and not alt.get(k):
            alt[k] = v


def norm(s):
    return re.sub(r'[^a-zäöüß]', '', s.lower())


def main():
    roh = json.loads(gzip.decompress(
        (APP / 'assets/daten/gewaesser_at.json.gz').read_bytes()))
    bez, gem = roh['bezirke'], roh['gemeinden']
    # Schlüssel „ID|Bezirk“: Ein Fluss hat in jedem Bezirk einen Eintrag.
    osm = {f'{x[0]}|{bez[gem[x[5][0]][1] if x[5] else x[7]][0]}': x
           for x in roh['gewaesser']}
    fische = set(re.findall(r"id: '([^']+)'",
                            (APP / 'lib/data/fische.dart').read_text()))

    gut, weg, offen, teil = {}, [], 0, {}
    for datei in sorted(ORDNER.glob('*.json')):
        if datei.name in ('geometrie.json', 'hand.json'):
            continue
        for e in json.loads(datei.read_text()):
            if e.get('status') != 'geprueft':
                offen += 1
                teil_merken(teil, e, osm, fische)
                continue
            i, fehler = f"{e.get('osm_id')}|{e.get('bezirk')}", []
            if i not in osm:
                fehler.append('OSM-ID mit diesem Bezirk nicht in der Liste')
            else:
                x = osm[i]
                if norm(x[1]) != norm(e['name']):
                    fehler.append(f'Name in der Liste ist {x[1]}')
            for feld in ('kartenverkauf', 'fischarten', 'url', 'quelle',
                         'stand', 'beleg_ort'):
                if not e.get(feld):
                    fehler.append(f'{feld} fehlt')
            if len(set(e.get('fischarten') or [])) == 1:
                fehler.append('nur eine Fischart belegt')
            if fremd := set(e.get('fischarten') or []) - fische:
                fehler.append(f'unbekannte Fische {fremd}')
            if not str(e.get('url', '')).startswith('http'):
                fehler.append('url ungültig')
            for p in e.get('preise') or []:
                if not isinstance(p.get('euro'), (int, float)) or not 0 < p['euro'] < 5000:
                    fehler.append(f'Preis unplausibel {p}')
            if i in gut:
                fehler.append('doppelt')
            if fehler:
                weg.append((datei.stem, e.get('name'), fehler))
            else:
                gut[i] = e

    hand = json.loads((ORDNER / 'hand.json').read_text()) \
        if (ORDNER / 'hand.json').exists() else {}
    geo = geometrien(sorted({i.split('|')[0] for i in gut} | {h['osm_id'] for h in hand.values()}))

    aus = {}
    for hid, h in hand.items():
        g = geo.get(h['osm_id'])
        punkt, m = lage(g, h['lat'], h['lon']) if g else (None, None)
        if not punkt or m > 300:
            weg.append(('hand', hid, [f'Lage nicht bestätigt ({m and round(m)} m)']))
            continue
        aus[hid] = {'lat': punkt[0], 'lon': punkt[1]}
    for i, e in gut.items():
        g, x = geo.get(i.split('|')[0]), osm[i]
        if not g:
            weg.append(('lage', e['name'], ['OSM-Geometrie nicht gefunden']))
            continue
        punkt, m = lage(g, x[3], x[4])
        if not punkt or m > 300 or norm(g['name']) not in {
                norm(t) for t in [x[1], *x[1].split('/')]}:
            weg.append(('lage', e['name'], [f'Lage/Name passt nicht ({g["name"]}, '
                                            f'{m and round(m)} m)']))
            continue
        jahr = re.search(r'20\d\d', str(e['stand']))
        alt = (f'Angaben von {jahr[0]} – frag vor dem Fischen kurz nach.'
               if jahr and int(jahr[0]) < 2025
               and 'älter' not in (e.get('hinweis') or '') else '')
        hinweis = ' '.join(t for t in (
            f"Gilt für: {e['abschnitt']}." if e.get('abschnitt') else '',
            e.get('hinweis') or '', alt) if t)
        a = {'lat': punkt[0], 'lon': punkt[1], 'fische': e['fischarten'],
             'preise': [[p['art'], p['euro']] for p in e.get('preise') or []],
             'kauf': e['kartenverkauf'], 'quelle': e['quelle'],
             'stand': str(e['stand']), 'url': e['url']}
        if e.get('beschreibung'):
            a['text'] = e['beschreibung']
        extra = ORDNER.parent / 'regeln.json'
        regeln = json.loads(extra.read_text()).get(i, {}).get('schonzeiten') \
            if extra.exists() else None
        if regeln or e.get('schonzeiten'):
            a['regeln'] = regeln or e['schonzeiten']
        if hinweis:
            a['hinweis'] = hinweis
        aus[i] = a

    # Halbfertiges: ohne grünes Häkchen, aber nichts geht verloren.
    teil = {i: e for i, e in teil.items() if i not in aus}
    geo = geometrien(sorted({i.split('|')[0] for i in teil}))
    for i, e in teil.items():
        g, x = geo.get(i.split('|')[0]), osm[i]
        punkt, m = lage(g, x[3], x[4]) if g else (None, None)
        if not punkt or m > 300:
            punkt = (x[3], x[4])
        a = {'lat': punkt[0], 'lon': punkt[1], 'gruen': False,
             'hinweis': 'Teilweise recherchiert, noch nicht vollständig '
                        'geprüft – bitte vor dem Fischen nachfragen.'}
        for ziel, feld in (('fische', 'fischarten'), ('kauf', 'kartenverkauf'),
                           ('quelle', 'quelle'), ('url', 'url'),
                           ('stand', 'stand')):
            if e.get(feld):
                a[ziel] = e[feld] if feld == 'fischarten' else str(e[feld])
        if e.get('preise'):
            a['preise'] = [[p['art'], p['euro']] for p in e['preise']]
        aus[i] = a

    ZIEL.write_text(json.dumps({'gewaesser': aus}, ensure_ascii=False,
                               separators=(',', ':'), sort_keys=True))
    for w in weg:
        print('KEIN HÄKCHEN', *w)
    print(f'{len(teil)} weitere mit Teil-Infos ohne Häkchen')
    print(f'{len(aus) - len(teil)} mit Häkchen ({len(hand)} von Hand gepflegte geprüft), '
          f'{len(weg)} abgelehnt, {offen} offen')


if __name__ == '__main__':
    main()
