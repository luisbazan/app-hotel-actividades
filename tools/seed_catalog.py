#!/usr/bin/env python3
"""Siembra el catálogo de actividades y guías del hotel vira-vira.

Actividades reales de la oferta de &Beyond Vira Vira (Pucón, Chile).
Bypass de rules via OAuth del firebase CLI.

Uso:  python3 tools/seed_catalog.py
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
        'es': {'stringValue': es},
        'en': {'stringValue': en},
        'pt': {'stringValue': pt},
    }}}


def s(v):
    return {'stringValue': v} if v is not None else {'nullValue': None}


def activity(doc_id, name, desc, category, minutes, km, difficulty,
             bring, meeting, image_slug):
    fields = {
        'hotelId': s(HOTEL),
        'name': l10n(*name),
        'description': l10n(*desc),
        'category': s(category),
        'durationMinutes': {'integerValue': minutes},
        'meetingPoint': s(meeting),
        'whatToBring': {'arrayValue': {'values': [
            l10n(b, b, b) for b in bring]}},
        'isActive': {'booleanValue': True},
        'imageUrl': s(
            f'https://picsum.photos/seed/{image_slug}/800/500'
            if image_slug else None),
    }
    if km is not None:
        fields['distanceKm'] = {'doubleValue': km}
    if difficulty:
        fields['difficulty'] = s(difficulty)
    return doc_id, {'fields': fields}


def guide(doc_id, name, years, specialty, langs, bio, image_slug):
    return doc_id, {'fields': {
        'displayName': s(name),
        'yearsExperience': {'integerValue': years},
        'specialty': s(specialty),
        'languages': {'arrayValue': {'values': [s(l) for l in langs]}},
        'bio': s(bio),
        'photoUrl': s(
            f'https://picsum.photos/seed/{image_slug}/400/400'
            if image_slug else None),
    }}


ACTIVITIES = [
    activity(
        'trek-villarrica',
        ('Ascenso al Volcán Villarrica',
         'Villarrica Volcano Ascent',
         'Ascensão ao Vulcão Villarrica'),
        ('Cumbre del volcán activo (2.847 m) con guía certificado: vistas '
         'de 5 lagos y el cráter con fumarolas. Salida antes del amanecer.',
         'Summit the active volcano (2,847 m) with a certified guide: '
         'views of 5 lakes and the smoking crater. Pre-dawn departure.',
         'Cume do vulcão ativo (2.847 m) com guia certificado: vistas '
         'de 5 lagos e a cratera fumegante. Saída antes do amanhecer.'),
        'trekking', 420, 8.0, 'hard',
        ['Crampones y casco (incluidos)', 'Ropa de alta montaña',
         'Bloqueador solar', 'Agua y snacks'],
        'Lobby principal', 'volcano-summit'),
    activity(
        'trek-huerquehue',
        ('Sendero Los Lagos — PN Huerquehue',
         'Los Lagos Trail — Huerquehue NP',
         'Trilha Los Lagos — PN Huerquehue'),
        ('Bosque de araucarias y coigües hasta los lagos Chico, Verde y '
         'Toro, con vistas del volcán Villarrica en cada paso.',
         'Araucaria and coihue forest up to Chico, Verde and Toro lakes, '
         'with views of Villarrica volcano at every step.',
         'Floresta de araucárias e coihues até as lagoas Chico, Verde e '
         'Toro, com vistas do vulcão Villarrica a cada passo.'),
        'trekking', 300, 12.5, 'moderate',
        ['Botas de trekking', 'Cortaviento', 'Agua 1,5 L', 'Picnic (incluido)'],
        'Lobby principal', 'araucaria-trail'),
    activity(
        'ride-hacienda',
        ('Cabalgata por la Hacienda',
         'Hacienda Horseback Ride',
         'Cavalgada pela Hacienda'),
        ('Caballos criollos del propio criadero del hotel. Recorrido por '
         'praderas, el río Liucura y bosque nativo, apto para todos los '
         'niveles.',
         'Criollo horses from the hotel’s own stables. Ride across '
         'meadows, the Liucura river and native forest, all levels.',
         'Cavalos crioulos do próprio haras do hotel. Passeio por prados, '
         'o rio Liucura e floresta nativa, todos os níveis.'),
        'equestrian', 120, 6.0, 'easy',
        ['Pantalón largo', 'Zapato cerrado', 'Casco (incluido)'],
        'Caballerizas de la hacienda', 'criollo-horses'),
    activity(
        'raft-trancura',
        ('Rafting Río Trancura',
         'Trancura River Rafting',
         'Rafting no Rio Trancura'),
        ('Rápidos clase 3 y 4 entre valles y barrancos: El Cruce, La '
         'Leona, El Muro y La Pasarela. Octubre a mayo.',
         'Class 3-4 rapids through valleys and gorges: El Cruce, La '
         'Leona, El Muro and La Pasarela. October to May.',
         'Rápidos classe 3-4 entre vales e desfiladeiros: El Cruce, La '
         'Leona, El Muro e La Pasarela. Outubro a maio.'),
        'water', 180, None, 'moderate',
        ['Traje de baño', 'Toalla', 'Equipo completo (incluido)'],
        'Lobby principal', 'whitewater-raft'),
    activity(
        'float-liucura',
        ('Floating Río Liucura',
         'Liucura River Drift',
         'Flutuação no Rio Liucura'),
        ('Descenso tranquilo en bote por el Liucura: paisaje, aves y la '
         'cordillera sin esfuerzo.',
         'A gentle drift-boat float down the Liucura: scenery, birds '
         'and the Andes, effort-free.',
         'Descida tranquila de bote pelo Liucura: paisagem, aves e a '
         'cordilheira sem esforço.'),
        'water', 120, None, 'easy',
        ['Casaco liviano', 'Bloqueador solar'],
        'Muelle del hotel', 'river-drift'),
    activity(
        'fish-liucura',
        ('Pesca con Mosca — Catch & Release',
         'Fly Fishing — Catch & Release',
         'Pesca com Mosca — Catch & Release'),
        ('Truchas arcoíris y café en el Liucura con guía pescador. '
         'Equipo Sage incluido. Temporada: octubre a mayo.',
         'Rainbow and brown trout on the Liucura with a fishing guide. '
         'Sage gear included. Season: October to May.',
         'Trutas arco-íris e marrom no Liucura com guia pescador. '
         'Equipamento Sage incluído. Temporada: outubro a maio.'),
        'water', 240, None, 'easy',
        ['Vestir capas', 'Licencia de pesca (gestiona el hotel)'],
        'Lobby principal', 'fly-fishing'),
    activity(
        'bike-valley',
        ('Mountain Bike Valle del Liucura',
         'Liucura Valley Mountain Biking',
         'Mountain Bike no Vale do Liucura'),
        ('Rutas de ripio y single track entre praderas y bosque nativo '
         'con el Villarrica de fondo. E-bikes disponibles.',
         'Gravel and single-track routes through meadows and native '
         'forest with Villarrica as backdrop. E-bikes available.',
         'Rotas de cascalho e single track entre prados e floresta '
         'nativa com o Villarrica ao fundo. E-bikes disponíveis.'),
        'bike', 150, 18.0, 'moderate',
        ['Ropa cómoda', 'Casco y bici (incluidos)', 'Agua'],
        'Caballerizas de la hacienda', 'mtb-valley'),
    activity(
        'culture-mapuche',
        ('Experiencia Mapuche — Ruka y Telar',
         'Mapuche Experience — Ruka & Weaving',
         'Experiência Mapuche — Ruka e Tecelagem'),
        ('Visita a una ruka tradicional con una familia mapuche de la '
         'zona: cocina, tejido en telar y el significado de la cultura '
         'ancestral.',
         'Visit a traditional ruka with a local Mapuche family: cooking, '
         'loom weaving and the meaning of the ancestral culture.',
         'Visita a uma ruka tradicional com uma família mapuche local: '
         'cozinha, tecelagem em tear e o significado da cultura ancestral.'),
        'culture', 150, None, 'easy',
        ['Ropa cómoda', 'Cámara'],
        'Lobby principal', 'mapuche-ruka'),
    activity(
        'farm-garden',
        ('Tour de la Granja y Quesería',
         'Farm & Cheese Factory Tour',
         'Tour da Granja e Queijaria'),
        ('De la tierra a la mesa: huerto orgánico, invernaderos, quesería '
         'y degustación en la hacienda.',
         'Farm-to-table: organic vegetable garden, greenhouses, the '
         'cheese factory and a tasting at the hacienda.',
         'Da terra à mesa: horta orgânica, estufas, a queijaria e uma '
         'degustação na hacienda.'),
        'culture', 90, None, 'easy',
        ['Zapato cómodo'],
        'Recepción del hotel', 'farm-tour'),
    activity(
        'bird-watching',
        ('Avistamiento de Aves',
         'Birdwatching',
         'Observação de Aves'),
        ('Cóndores, carpinteros, chucaos y rayaditos en el bosque '
         'templado lluvioso con guía naturalista y prismáticos.',
         'Condors, woodpeckers, chucaos and rayaditos in the temperate '
         'rainforest with a naturalist guide and binoculars.',
         'Condores, pica-paus, chucaos e rayaditos na floresta temperada '
         'com guia naturalista e binóculos.'),
        'trekking', 180, 5.0, 'easy',
        ['Ropa neutra', 'Prismáticos (incluidos)', 'Agua'],
        'Lobby principal', 'birdwatching'),
    activity(
        'forest-therapy',
        ('Terapia de Bosque — Shinrin-yoku',
         'Forest Therapy — Shinrin-yoku',
         'Terapia de Floresta — Shinrin-yoku'),
        ('Inmersión guiada en el bosque nativo: respiración, silencio y '
         'conexión con el entorno patagónico.',
         'Guided immersion in the native forest: breathing, silence and '
         'connection with the Patagonian surroundings.',
         'Imersão guiada na floresta nativa: respiração, silêncio e '
         'conexão com o entorno patagônico.'),
        'wellness', 120, 2.0, 'easy',
        ['Ropa abrigada en capas'],
        'Recepción del hotel', 'forest-bath'),
    activity(
        'yoga-river',
        ('Yoga junto al Río',
         'Riverside Yoga',
         'Yoga à Beira do Rio'),
        ('Sesión de yoga al aire libre junto al Liucura para todos los '
         'niveles; mats incluidos.',
         'Outdoor yoga session by the Liucura for all levels; mats '
         'included.',
         'Sessão de yoga ao ar livre à beira do Liucura para todos os '
         'níveis; mats incluídos.'),
        'wellness', 60, None, 'easy',
        ['Ropa cómoda'],
        'Orilla del río', 'river-yoga'),
]

GUIDES = [
    guide('guide-catalina', 'Catalina Ñancul', 9, 'Montaña y volcanes',
          ['es', 'en'],
          'Guía de montaña certificada ENAM; más de 80 cumbres del '
          'Villarrica. Especialista en glaciología de la zona.',
          'guide-catalina'),
    guide('guide-mario', 'Mario Curileo', 14, 'Cabalgatas y criaderos',
          ['es'],
          'Capataz del criadero de la hacienda. Crió y domó la mayoría '
          'de los caballos criollos del hotel.',
          'guide-mario'),
    guide('guide-sofia', 'Sofía Retamal', 7, 'Pesca con mosca y ríos',
          ['es', 'en', 'pt'],
          'Guía de pesca certificada FFI; conoce cada pozón del '
          'Liucura y del Trancura.',
          'guide-sofia'),
]


def put(token, path, doc_id, body):
    req = urllib.request.Request(
        f'{BASE}/{path}/{doc_id}', data=json.dumps(body).encode(),
        method='PATCH',
        headers={'Authorization': f'Bearer {token}',
                 'Content-Type': 'application/json'})
    urllib.request.urlopen(req)


def main():
    token = access_token()
    for doc_id, body in ACTIVITIES:
        put(token, f'hotels/{HOTEL}/activities', doc_id, body)
        print(f'activity {doc_id}')
    for doc_id, body in GUIDES:
        put(token, f'hotels/{HOTEL}/staff', doc_id, body)
        print(f'guide    {doc_id}')
    print('OK')


if __name__ == '__main__':
    main()
