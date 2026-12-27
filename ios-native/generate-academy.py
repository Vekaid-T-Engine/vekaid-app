#!/usr/bin/env python3
"""Regenerate the native Academy data from versioned web sources. No JS or network."""
import argparse
import hashlib
import json
import re
import subprocess
from collections import Counter
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parent.parent
DEST = ROOT / 'ios-native/Sources/VEKAIDNative/AcademyResources'
PIN = '4ed08898fbc87f2257c5e3621ca41d09aff8dbe5'
LABELS = (
    'Academy', 'Cours, exercices et révisions hors connexion', 'Session quotidienne',
    '{n} fiches à réviser', '{n} / {n} étudiées · pas une certification', 'Commencer une révision',
    'Parcours certifications', 'Parcours métiers', 'Rechercher une compétence', 'Déjà étudiée',
    'À découvrir', 'Fiche pédagogique', 'Comprendre', 'Vérifier', 'Pratiquer',
    'Enregistrement impossible. Réessaie.', 'À revoir aujourd’hui.', 'Référence officielle',
    'Source : référentiel universel VEKAID, 25/11/2026 ; exercices pédagogiques complémentaires.',
    'Certification Center', 'Formations, badges et certifications', 'Type de formation',
    'Vérifie les conditions officielles avant inscription. Aucun paiement requis pour utiliser ce répertoire.',
    'Rechercher une certification', 'Toutes les ressources', 'Qualifications et badges gratuits',
    'Cours et labs gratuits', 'À vérifier', 'Préparation gratuite, examen payant',
    'Certification gratuite', 'Qualification pratique', 'Badge / attestation de cours', 'Cours ou lab gratuit',
    'Conditions à vérifier', 'Examen payant', 'Priorité', 'Ouvrir le catalogue officiel',
    'Ouvrir la formation officielle', 'Copier le lien', 'Progression', 'À faire', 'En cours',
    'Terminé (déclaré)', 'Réviser dans Academy', 'Explorer les cours', 'Choisir un objectif professionnel',
    'Questions originales non officielles.', 'Correct. Prochaine révision dans {n} jour(s).',
    'Aucun résultat', 'Source', 'Type', 'Langue', 'Fermer',
    'Traduction automatique', 'Certaines fiches restent en français.',
    'Impossible de charger les données.', 'Réessayer', 'Lien copié', 'Effacer',
)

def assemble(ref):
    if not re.fullmatch(r'[0-9a-f]{40}', ref):
        raise ValueError('Provide an exact source commit SHA.')
    hashes = {}
    def read(path):
        data = subprocess.check_output(['git', 'show', f'{ref}:{path}'], cwd=ROOT, timeout=15)
        hashes[path] = hashlib.sha256(data).hexdigest()
        return data.decode('utf-8')
    def field(src, prefix):
        matches = [line[len(prefix):-1] for line in src.splitlines()
                   if line.startswith(prefix) and line.endswith(';')]
        if len(matches) != 1:
            raise ValueError(f'Expected exactly one JSON field {prefix}')
        return json.loads(matches[0])
    def require_https(value):
        parts = urlsplit(value)
        if parts.scheme != 'https' or not parts.hostname or parts.username or parts.password:
            raise ValueError(f'Expected HTTPS link without credentials: {value!r}')

    raw = read('v23-data.js')
    official = field(raw, 'const academyLessons=')
    careers = field(raw, 'const careerPaths=')
    extras = field(raw, 'const extraPacks=')
    extra_keys = field(raw, 'const extraKeys=')
    base_ui = {row[0]: row for row in field(raw, 'const localeRows=')}
    lesson_source = read('locale-lessons.js')
    authored = field(lesson_source, 'window.VEKAID_LESSON_PACKS=')
    addon = {row[0]: row for row in field(lesson_source, 'window.VEKAID_UI_ADDON=')}
    reviewed = field(read('locale-lab.js'), 'window.VEKAID_REVIEWED_LAB=')
    certifications = field(read('certifications.js'), 'window.VEKAID_CERTIFICATIONS=')
    # Owner-requested native addition checked against Microsoft Learn; retain the pinned web snapshot.
    native_addition = {
        'domain': 'data',
        'id': 'dp700',
        'linkKind': 'catalogue',
        'name': 'Microsoft Certified: Fabric Data Engineer Associate (DP-700)',
        'note': 'Préparation gratuite ; examen payant.',
        'preparationURL': 'https://learn.microsoft.com/en-us/training/courses/dp-700t00',
        'priority': 2,
        'query': 'Microsoft Fabric',
        'studyGuideURL': 'https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/dp-700',
        'type': 'paid',
        'url': 'https://learn.microsoft.com/en-us/credentials/certifications/fabric-data-engineer-associate/',
    }
    certifications['items'].insert(0, native_addition)
    locales = ['fr', 'en', 'de', 'zh-Hans', *extras.keys()]
    if len(set(locales)) != 16 or len(official) == 0:
        raise ValueError('Unexpected curriculum or locale schema.')
    def good(candidate, canonical):
        return (isinstance(candidate, list) and len(candidate) == len(canonical)
                and all(isinstance(s, str) and s.strip() and len(s) <= 5000 for s in candidate)
                and candidate[7:] == canonical[7:] and candidate[4] != candidate[5])
    for row in official:
        assert 7 <= len(row) <= 8 and good(row, row)
        if len(row) == 8:
            require_https(row[7])
    for item in certifications['items']:
        for key in ('url', 'preparationURL', 'studyGuideURL'):
            if key in item:
                require_https(item[key])
    assert len({x['id'] for x in certifications['items']}) == len(certifications['items'])
    assert all(len(row) == 4 for row in careers)

    generated_files = {}
    proof = {}
    for code in locales:
        data = {} if code == 'fr' else json.loads(read(f'locales/{code}.json'))
        if code != 'fr' and (data['locale'] != code or data['machineTranslated'] is not True
                             or len(data['lessons']) != len(official)):
            raise ValueError(f'Unexpected schema in {code}')
        auto = data.get('lessons', official)
        human = authored.get(code, [None] * len(official))
        assert len(human) == len(official)
        lessons = []
        for i, original in enumerate(official):
            source, row = 'original', original
            if code != 'fr':
                if good(human[i], original):
                    source, row = 'authored', human[i]
                elif good(auto[i], original) and auto[i][:7] != original[:7]:
                    source, row = 'machine', auto[i]
                else:
                    source = 'fallback'
            lessons.append(dict(id=i, topic=row[0], title=row[1], explanation=row[2],
                                question=row[3], correct=row[4], incorrect=row[5],
                                practice=row[6], reference=row[7] if len(row) > 7 else None, source=source,
                                searchTerms=[original[0], original[1]]))
        generated_ui = data.get('ui', {})
        extras_lookup = dict(zip(extra_keys, extras.get(code, [])))
        index = {'fr':0,'en':1,'de':2,'zh-Hans':3}
        add_index = {'fr':0,'en':1,'zh-Hans':2}
        def translate(key):
            direct = base_ui.get(key, [])
            extra = addon.get(key, [])
            i = index.get(code, 4)
            ai = add_index.get(code, 3)
            out = (reviewed.get(code, {}).get(key) or extras_lookup.get(key) or
                   (extra[ai] if ai < len(extra) else None) or
                   (direct[i] if i < len(direct) else None) or generated_ui.get(key))
            if isinstance(out, str) and out.strip() and out.count('{n}') == key.count('{n}'):
                return out
            return key
        keys = set(LABELS) | {k for a in careers for k in a[:3]} | {p['note'] for p in certifications['items']}
        ui = {key: translate(key) for key in sorted(keys)}
        fallback_ui = sorted(key for key in keys if code != 'fr' and ui[key] == key
                             and key not in ('Academy', 'Certification Center'))
        provenance = dict(Counter(x['source'] for x in lessons))
        proof[code] = {'lessons': provenance, 'unchangedUILabelKeys': fallback_ui}
        generated_files[f'Academy-{code}.json'] = {
            'locale':code, 'lessons': lessons, 'ui':ui, 'fallbackUI': fallback_ui,
        }
    generated_files['Academy-index.json'] = {'schema':1, 'sourceCommit':ref,
            'locales':locales, 'lessonCount':len(official),
            'careers':[dict(id=i, name=p[0], skills=p[1], practice=p[2], query=p[3]) for i,p in enumerate(careers)],
            'certifications':certifications['items'], 'certificationChecked':certifications['checked'],
            'sourceDigests':hashes, 'coverage':proof}
    return generated_files

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source-ref', default=PIN)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    files = assemble(args.source_ref)
    for name,value in files.items():
        content = (json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(',',':')) + '\n').encode()
        target = DEST / name
        if args.check:
            if not target.is_file() or target.read_bytes() != content:
                raise SystemExit(f'Stale generated file: {target}')
        else:
            DEST.mkdir(parents=True, exist_ok=True)
            target.write_bytes(content)
    # The separately authored native practice pack is not generated from the web
    # source. Keep exact reproducibility for all generated files and validate its
    # distinct stable IDs in AcademyPracticeBank / Swift tests.
    native_practice = {'Academy-practice-v1.json'}
    actual_names = {p.name for p in DEST.glob('Academy-*.json')}
    if actual_names - native_practice != set(files):
        raise SystemExit('Unexpected or stale Academy resource names.')
    practice = DEST / 'Academy-practice-v1.json'
    if not practice.is_file():
        raise SystemExit('Missing native Academy practice pack.')
    pack = json.loads(practice.read_text(encoding='utf-8'))
    if pack.get('schema') != 1 or not all(pack.get('languages', {}).get(code) for code in ('fr', 'en')):
        raise SystemExit('Invalid native Academy practice pack.')
    idx = files['Academy-index.json']
    print(f"{idx['lessonCount']} lessons, {len(idx['locales'])} locales, {len(idx['certifications'])} certifications, {len(idx['careers'])} career paths; {idx['sourceCommit']}")
    for lang,proof in idx['coverage'].items():
        print(lang, proof['lessons'], len(proof['unchangedUILabelKeys']), 'unchanged UI keys')

if __name__ == '__main__':
    main()
