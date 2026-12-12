#!/usr/bin/env python3
"""Agrega un recorrido de ejemplo (track + waypoints) a una actividad.

Patch a hotels/vira-vira/activities/trek-huerquehue con un sendero
plausible del circuito Los Lagos (PN Huerquehue): salida en Lago
Tinquilco, cascada Ñirrico, Lago Chico, Lago Verde.

Uso:  python3 tools/seed_trail.py [activityId]
"""
import json, urllib.request, pathlib, sys

PROJECT = 'andbeyond-7355f'
HOTEL = 'vira-vira'
BASE = (f'https://firestore.googleapis.com/v1/projects/{PROJECT}'
        f'/databases/(default)/documents')
CLIENT_ID = ('563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6'
             '.apps.googleusercontent.com')
CLIENT_SECRET = 'j9iVZfS8kkCEFUPaAeJV0sAi'
CFG = pathlib.Path.home() / '.config/configstore/firebase-tools.json'


def access_token():
    rt = json.loads(CFG.read_text())['tokens']['refresh_token']
    req = urllib.request.Request(
        'https://www.googleapis.com/oauth2/v3/token',
        data=json.dumps({
            'grant_type': 'refresh_token', 'refresh_token': rt,
            'client_id': CLIENT_ID, 'client_secret': CLIENT_SECRET,
        }).encode(),
        headers={'Content-Type': 'application/json'})
    return json.loads(urllib.request.urlopen(req).read())['access_token']


def l10n(es, en, pt):
    return {'mapValue': {'fields': {
        'es': {'stringValue': es}, 'en': {'stringValue': en},
        'pt': {'stringValue': pt}}}}

def s(v): return {'stringValue': v}
def d(v): return {'doubleValue': v}

# Track plausible: Tinquilco → bosque → lagos (ascenso con zig-zags)
TRACK = [
    (-39.1558, -71.6728), (-39.1552, -71.6734), (-39.1544, -71.6739),
    (-39.1538, -71.6745), (-39.1531, -71.6748), (-39.1524, -71.6753),
    (-39.1518, -71.6759), (-39.1510, -71.6762), (-39.1504, -71.6768),
    (-39.1497, -71.6773), (-39.1490, -71.6777), (-39.1482, -71.6781),
    (-39.1476, -71.6786), (-39.1469, -71.6790), (-39.1462, -71.6793),
    (-39.1455, -71.6797), (-39.1448, -71.6801), (-39.1441, -71.6806),
    (-39.1435, -71.6811), (-39.1429, -71.6816), (-39.1422, -71.6820),
    (-39.1416, -71.6825), (-39.1410, -71.6829), (-39.1404, -71.6833),
    (-39.1398, -71.6836), (-39.1393, -71.6840), (-39.1388, -71.6843),
    (-39.1383, -71.6847), (-39.1378, -71.6850), (-39.1373, -71.6852),
]

WAYPOINTS = [
    (-39.1558, -71.6728, 'start', 'Salida — Lago Tinquilco',
     'Start — Tinquilco Lake', 'Partida — Lago Tinquilco'),
    (-39.1469, -71.6790, 'viewpoint', 'Mirador Cascada Ñirrico',
     'Ñirrico Waterfall Viewpoint', 'Mirante Cascata Ñirrico'),
    (-39.1422, -71.6820, 'rest', 'Descanso del Bosque',
     'Forest Rest Stop', 'Descanso da Floresta'),
    (-39.1388, -71.6843, 'water', 'Lago Chico',
     'Lago Chico', 'Lago Chico'),
    (-39.1373, -71.6852, 'finish', 'Lago Verde',
     'Lago Verde', 'Lago Verde'),
]

def mv(fields):
    return {'mapValue': {'fields': fields}}


def main():
    activity_id = sys.argv[1] if len(sys.argv) > 1 else 'trek-huerquehue'
    trail = mv({
        'points': {'arrayValue': {'values': [
            mv({'lat': d(la), 'lng': d(lo)}) for la, lo in TRACK]}},
        'waypoints': {'arrayValue': {'values': [
            mv({'lat': d(la), 'lng': d(lo), 'type': s(t),
                'name': l10n(es, en, pt)})
            for la, lo, t, es, en, pt in WAYPOINTS]}},
    })
    body = {'fields': {'trail': trail}}
    req = urllib.request.Request(
        f'{BASE}/hotels/{HOTEL}/activities/{activity_id}'
        '?updateMask.fieldPaths=trail',
        data=json.dumps(body).encode(), method='PATCH',
        headers={'Authorization': f'Bearer {access_token()}',
                 'Content-Type': 'application/json'})
    urllib.request.urlopen(req)
    print(f'trail sembrado en {activity_id}: '
          f'{len(TRACK)} puntos, {len(WAYPOINTS)} waypoints')


if __name__ == '__main__':
    main()
