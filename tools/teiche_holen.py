"""Wasserflächen ohne Namen (ab 0,1 ha) und Angelplätze aus einem OSM-Export.

Aufruf: python teiche_holen.py teiche.geojsonseq teiche.json.gz
Ausgabe: [[id, lat, lon, ha, {tags}], …] – der Punkt liegt sicher im Wasser.
"""
import gzip
import json
import math
import sys

import shapely
from shapely.geometry import shape

OHNE = {'river', 'stream', 'canal', 'wastewater', 'lock', 'fountain',
        'reflecting_pool', 'basin', 'drain', 'ditch', 'stream_pool'}
TAGS = ('name', 'water', 'landuse', 'leisure', 'club', 'fishing', 'operator',
        'access', 'website')

aus = []
with open(sys.argv[1], encoding='utf-8') as f:
    for zeile in f:
        zeile = zeile.strip().lstrip('\x1e')
        if not zeile:
            continue
        x = json.loads(zeile)
        p = x.get('properties') or {}
        angeln = 'fishing' in (p.get('leisure'), p.get('club')) or 'fishing' in p
        if p.get('water') in OHNE or (p.get('name') and not angeln):
            continue
        g = shapely.make_valid(shape(x['geometry']))
        m = g.representative_point()
        ha = g.area * 111320 ** 2 * math.cos(math.radians(m.y)) / 1e4
        if ha < 0.1 and not angeln:
            continue
        aus.append([f"{p.get('@type', 'x')[:1]}{p.get('@id', '')}",
                    round(m.y, 5), round(m.x, 5), round(ha, 2),
                    {k: p[k] for k in TAGS if k in p}])
with gzip.open(sys.argv[2], 'wt', encoding='utf-8') as f:
    json.dump(aus, f, ensure_ascii=False, separators=(',', ':'))
print(len(aus), 'Flächen und Angelplätze')
