#!/usr/bin/env python3
"""Genera un linkToken demo en Firestore (bypass de rules via OAuth).

Uso:  python3 tools/make_token.py [stayId]
Requiere: firebase CLI logueado (lee el refresh token de configstore).
"""
import json, sys, secrets, string, urllib.request, pathlib, datetime

PROJECT = 'andbeyond-7355f'
CLIENT_ID = '563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com'
CLIENT_SECRET = 'j9iVZfS8kkCEFUPaAeJV0sAi'
CFG = pathlib.Path.home() / '.config/configstore/firebase-tools.json'


def post(url, payload, headers=None):
    req = urllib.request.Request(
        url, data=json.dumps(payload).encode(), method='POST',
        headers={'Content-Type': 'application/json', **(headers or {})})
    return json.loads(urllib.request.urlopen(req).read())


def access_token():
    rt = json.loads(CFG.read_text())['tokens']['refresh_token']
    return post('https://www.googleapis.com/oauth2/v3/token', {
        'grant_type': 'refresh_token', 'refresh_token': rt,
        'client_id': CLIENT_ID, 'client_secret': CLIENT_SECRET,
    })['access_token']


def main():
    stay_id = sys.argv[1] if len(sys.argv) > 1 else 'demo-stay-1'
    # Mismo formato que FirestoreLinkTokenDataSource._shortCode:
    # prefijo hotel + 6 chars sin ambiguos (sin 0, O, 1, I, L).
    alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'
    token = 'VIR-' + ''.join(secrets.choice(alphabet) for _ in range(6))
    now = datetime.datetime.now(datetime.timezone.utc)
    exp = now + datetime.timedelta(hours=48)
    fmt = lambda d: d.strftime('%Y-%m-%dT%H:%M:%S.') + f'{d.microsecond // 1000:03d}Z'
    body = {'fields': {
        'stayId': {'stringValue': stay_id},
        'issuedBy': {'stringValue': 'reception-demo'},
        'issuedAt': {'timestampValue': fmt(now)},
        'expiresAt': {'timestampValue': fmt(exp)},
        'consumedAt': {'nullValue': None},
        'consumedBy': {'nullValue': None},
        'revoked': {'booleanValue': False},
    }}
    url = (f'https://firestore.googleapis.com/v1/projects/{PROJECT}'
           f'/databases/(default)/documents/linkTokens/{token}')
    req = urllib.request.Request(
        url, data=json.dumps(body).encode(), method='PATCH',
        headers={'Authorization': f'Bearer {access_token()}',
                 'Content-Type': 'application/json'})
    urllib.request.urlopen(req)
    print(token)


if __name__ == '__main__':
    main()
