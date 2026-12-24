"""Umrisse der Gewässer für das Antippen auf der Karte.

Aufruf (nach `osmium export` wie in .github/workflows/gewaesser.yml, mit
Fließgewässern, Wasserflächen und Verwaltungsgrenzen):
  python geometrie_holen.py daten.geojsonseq

Liest apps/austro_angler/assets/daten/gewaesser_at.json.gz und schreibt
daneben geometrie.json.gz:
  {"l": {schluessel: [linie, ...]}, "f": {schluessel: [ring, ...]}}
Schlüssel wie in der App: "ID|Bezirk" (OSM) bzw. ID (von Hand gepflegt).
Linie/Ring: [lat, lon, dlat, dlon, ...] in 1/100000 Grad.
"""

import gzip
import json
import re
import sys
from collections import defaultdict
from pathlib import Path

import shapely
from shapely.geometry import Point, shape
from shapely.strtree import STRtree

APP = Path(__file__).resolve().parent.parent / 'apps' / 'austro_angler'
DATEN = APP / 'assets' / 'daten'


def kodieren(koordinaten):
    aus, alt = [], (0, 0)
    for lon, lat in koordinaten:
        neu = (round(lat * 1e5), round(lon * 1e5))
        if aus and neu == alt:
            continue
        aus += [neu[0] - alt[0], neu[1] - alt[1]]
        alt = neu
    return aus


def lesen(pfad):
    linien, flaechen, bezirke, wien = [], [], [], []
    with open(pfad, encoding='utf-8') as f:
        for zeile in f:
            zeile = zeile.strip().lstrip('\x1e')
            if not zeile:
                continue
            feat = json.loads(zeile)
            p, g = feat.get('properties') or {}, feat.get('geometry')
            name = (p.get('name') or '').strip()
            if not g or not name:
                continue
            osmid = f"{p.get('@type', 'x')[:1]}{p.get('@id', '')}"
            flaeche = g['type'] in ('Polygon', 'MultiPolygon')
            if p.get('boundary') == 'administrative':
                if flaeche and p.get('admin_level') == '6':
                    bezirke.append(shapely.make_valid(shape(g)))
                elif flaeche and p.get('admin_level') == '4' and name == 'Wien':
                    wien.append(shapely.make_valid(shape(g)))
            elif p.get('waterway') in ('river', 'stream', 'canal'):
                if g['type'] == 'LineString':
                    linien.append((name, osmid, shape(g)))
            elif flaeche and (p.get('natural') == 'water'
                              or p.get('landuse') == 'reservoir'):
                if p.get('water') not in ('river', 'stream', 'canal'):
                    flaechen.append((name, osmid,
                                     shapely.make_valid(shape(g))))
    return linien, flaechen, bezirke + wien


def main(eingabe):
    linien, flaechen, bezirke = lesen(eingabe)
    print(f'{len(linien)} Linien, {len(flaechen)} Flächen, '
          f'{len(bezirke)} Bezirke')
    daten = json.loads(gzip.open(DATEN / 'gewaesser_at.json.gz').read())
    bez_namen = [b[0] for b in daten['bezirke']]
    gem = daten['gemeinden']

    # Zusammenhängende, gleichnamige Fließgewässer (wie gewaesser_holen.py).
    eltern = list(range(len(linien)))

    def wurzel(i):
        while eltern[i] != i:
            eltern[i] = eltern[eltern[i]]
            i = eltern[i]
        return i

    nach_name = defaultdict(list)
    for i, (name, _, _) in enumerate(linien):
        nach_name[name.lower()].append(i)
    for idx in nach_name.values():
        geoms = [linien[i][2] for i in idx]
        a, b = STRtree(geoms).query(geoms, predicate='dwithin', distance=0.002)
        for x, y in zip(a, b):
            rx, ry = wurzel(idx[x]), wurzel(idx[y])
            if rx != ry:
                eltern[rx] = ry
    gruppen = defaultdict(list)
    for i in range(len(linien)):
        gruppen[wurzel(i)].append(i)
    linie_id = {l[1]: i for i, l in enumerate(linien)}

    flaeche_id = {f[1]: i for i, f in enumerate(flaechen)}
    flaeche_name = defaultdict(list)
    for i, (name, _, _) in enumerate(flaechen):
        for teil in {name, *name.split('/')}:
            flaeche_name[teil.strip().lower()].append(i)

    bez_baum = STRtree(bezirke)

    def bezirk_um(punkt):
        t = bez_baum.query(punkt, predicate='within')
        return bezirke[int(t[0])] if len(t) else None

    def gruppe_bei(name, punkt, grenze):
        idx = nach_name.get(name.lower())
        if not idx:
            return None
        i = min(idx, key=lambda i: linien[i][2].distance(punkt))
        return wurzel(i) if linien[i][2].distance(punkt) <= grenze else None

    def linien_von(gruppe, gebiet):
        teile = [linien[i][2] for i in gruppen[gruppe]]
        if gebiet is not None:
            drin = [t for t in teile
                    if gebiet.intersects(t.interpolate(0.5, normalized=True))]
            teile = drin or teile
        ganz = shapely.line_merge(shapely.union_all(teile))
        return [kodieren(t.simplify(0.0003).coords)
                for t in getattr(ganz, 'geoms', [ganz])]

    def ringe(i):
        g = flaechen[i][2].simplify(0.0002)
        return [kodieren(t.exterior.coords)
                for t in getattr(g, 'geoms', [g]) if t.geom_type == 'Polygon']

    def flaeche_bei(name, punkt, grenze):
        idx = flaeche_name.get(name.lower())
        if not idx:
            return None
        i = min(idx, key=lambda i: flaechen[i][2].distance(punkt))
        return i if flaechen[i][2].distance(punkt) <= grenze else None

    aus = {'l': {}, 'f': {}}
    fehlt = 0
    for e in daten['gewaesser']:
        orte = e[5]
        b = gem[orte[0]][1] if orte else e[7]
        schluessel = f'{e[0]}|{bez_namen[b]}'
        punkt = Point(e[4], e[3])
        if e[2] in ('f', 'b', 'k'):
            gruppe = (wurzel(linie_id[e[0]]) if e[0] in linie_id
                      else gruppe_bei(e[1], punkt, 0.02))
            if gruppe is None:
                fehlt += 1
                continue
            aus['l'][schluessel] = linien_von(gruppe, bezirk_um(punkt))
        else:
            i = flaeche_id.get(e[0])
            if i is None:
                i = flaeche_bei(e[1], punkt, 0.01)
            if i is None:
                fehlt += 1
                continue
            aus['f'][schluessel] = ringe(i)

    # Von Hand gepflegte Gewässer: über die zugeordneten OSM-Namen.
    quelle = (APP / 'lib' / 'data' / 'gewaesser.dart').read_text('utf-8')
    lage = {m[0]: Point(float(m[2]), float(m[1])) for m in re.findall(
        r"id: '([^']+)',\s*name: '[^']+'.*?position: LatLng\(([\d.]+), ([\d.]+)\)",
        quelle, re.S)}
    ohne = []
    for gid, _, namen in re.findall(
            r"'([\w-]+)': \(bezirk: '([^']*)', osmNamen: \[([^\]]*)\]", quelle):
        punkt = lage.get(gid)
        if punkt is None:
            continue
        for name in [n.strip().strip("'") for n in namen.split(',')
                     if n.strip()]:
            i = flaeche_bei(name, punkt, 0.03)
            if i is not None:
                aus['f'].setdefault(gid, []).extend(ringe(i))
                continue
            gruppe = gruppe_bei(name, punkt, 0.03)
            if gruppe is not None:
                aus['l'].setdefault(gid, []).extend(
                    linien_von(gruppe, bezirk_um(punkt)))
        if gid not in aus['f'] and gid not in aus['l']:
            ohne.append(gid)

    ziel = DATEN / 'geometrie.json.gz'
    with gzip.open(ziel, 'wt', encoding='utf-8', compresslevel=9) as f:
        json.dump(aus, f, separators=(',', ':'))
    print(f"{len(aus['l'])} Fließgewässer, {len(aus['f'])} Flächen, "
          f'{fehlt} ohne Umriss, von Hand ohne Umriss: {ohne}, '
          f'{ziel.stat().st_size // 1024} KB')


if __name__ == '__main__':
    main(sys.argv[1])
