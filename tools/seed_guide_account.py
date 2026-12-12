#!/usr/bin/env python3
"""Crea la cuenta staff de un guía y la enlaza a su perfil público.

- Usuario Firebase Auth (email/password) vía Identity Toolkit.
- Doc staff/{uid} con role=guide + guideId → hotels/{h}/staff/{guideId}
  (así la staff app sabe qué agenda/roster mostrarle).

Uso:  python3 tools/seed_guide_account.py
"""
import json, urllib.request, pathlib

PROJECT = 'andbeyond-7355f'
HOTEL = 'vira-vira'
EMAIL = 'guia@viravira.cl'
PASSWORD = 'Guia-2025'
NAME = 'Catalina Ñancul'
GUIDE_ID = 'guide-catalina'   # ya sembrado por seed_catalog.py

BASE = (f'https://firestore.googleapis.com/v1/projects/{PROJECT}'
        f'/databases/(default)/documents')
CLIENT_ID = ('563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6'
             '.apps.googleusercontent.com')
CLIENT_SECRET = 'j9iVZfS8kkCEFUPaAeJV0sAi'
CFG = pathlib.Path.home() / '.config/configstore/firebase-tools.json'

# API key web del proyecto (pública por diseño — no es secreto).
import re, sys
opt = pathlib.Path('packages/data_firebase/lib'
                   '/firebase_options_staff.dart').read_text()
API_KEY = re.search(r"apiKey: '([^']+)'", opt).group(1)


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


def signup(email, password):
    """signUp Identity Toolkit — retorna localId (uid)."""
    req = urllib.request.Request(
        'https://identitytoolkit.googleapis.com/v1/'
        f'accounts:signUp?key={API_KEY}',
        data=json.dumps({
            'email': email, 'password': password,
            'returnSecureToken': True}).encode(),
        headers={'Content-Type': 'application/json'})
    try:
        return json.loads(urllib.request.urlopen(req).read())['localId']
    except urllib.error.HTTPError as e:
        err = json.loads(e.read())
        if err['error']['message'] == 'EMAIL_EXISTS':
            # Ya existe → login para recuperar el uid.
            req = urllib.request.Request(
                'https://identitytoolkit.googleapis.com/v1/'
                f'accounts:signInWithPassword?key={API_KEY}',
                data=json.dumps({
                    'email': email, 'password': password,
                    'returnSecureToken': True}).encode(),
                headers={'Content-Type': 'application/json'})
            return json.loads(
                urllib.request.urlopen(req).read())['localId']
        raise


def s(v):
    return {'stringValue': v} if v is not None else {'nullValue': None}


uid = signup(EMAIL, PASSWORD)
tok = access_token()
doc = {'fields': {
    'email': s(EMAIL),
    'displayName': s(NAME),
    'hotelId': s(HOTEL),
    'role': s('guide'),
    'guideId': s(GUIDE_ID),
}}
req = urllib.request.Request(
    f'{BASE}/staff/{uid}',
    data=json.dumps(doc).encode(),
    headers={'Content-Type': 'application/json',
             'Authorization': f'Bearer {tok}'},
    method='PATCH')
urllib.request.urlopen(req)
print(f'OK — {EMAIL} uid={uid} role=guide guideId={GUIDE_ID}')
