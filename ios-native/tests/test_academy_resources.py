"""Portable Academy integrity tests (do not represent SwiftUI or iOS execution)."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import unittest

BASE = Path(__file__).resolve().parents[1]
ASSETS = BASE / 'Sources/VEKAIDNative/AcademyResources'
def read(name):
    return json.loads((ASSETS / f'Academy-{name}.json').read_text(encoding='utf-8'))

class AcademyResources(unittest.TestCase):
    def setUp(self):
        self.index = read('index')

    def test_exact_reproducibility(self):
        subprocess.run([sys.executable, str(BASE / 'generate-academy.py'), '--check'],
                       check=True, stdout=subprocess.DEVNULL)

    def test_16_locales_and_exact_stable_ids(self):
        self.assertEqual(len(set(self.index['locales'])), 16)
        self.assertEqual(self.index['lessonCount'], 49)
        for tag in self.index['locales']:
            with self.subTest(tag=tag):
                pack = read(tag)
                self.assertEqual(pack['locale'], tag)
                self.assertEqual([x['id'] for x in pack['lessons']], list(range(49)))
                orig = read('fr')
                for i, lesson in enumerate(pack['lessons']):
                    self.assertNotEqual(lesson['correct'], lesson['incorrect'])
                    self.assertEqual(lesson['reference'], orig['lessons'][i]['reference'])
                    self.assertEqual(lesson['searchTerms'], orig['lessons'][i]['searchTerms'])

    def test_human_and_machine_provenance(self):
        self.assertEqual(self.index['coverage']['en']['lessons'], {'authored': 49})
        self.assertEqual(self.index['coverage']['zh-Hans']['lessons'], {'authored': 49})
        self.assertEqual(self.index['coverage']['de']['lessons'], {'machine': 49})
        self.assertEqual(self.index['coverage']['ar']['lessons'], {'machine': 49})

    def test_preserves_every_web_certification_and_adds_only_official_dp700(self):
        ref = self.index['sourceCommit']
        raw = subprocess.check_output(
            ['git', 'show', f'{ref}:certifications.js'], cwd=BASE.parent, text=True, encoding='utf-8')
        prefix = 'window.VEKAID_CERTIFICATIONS='
        self.assertTrue(raw.startswith(prefix))
        web_items = json.loads(raw[len(prefix):].strip().removesuffix(';'))['items']
        self.assertEqual(len(web_items), 38)

        certifications = self.index['certifications']
        self.assertEqual(len(certifications), len(web_items) + 1)
        self.assertEqual(len({x['id'] for x in certifications}), len(certifications))
        self.assertEqual([x for x in certifications if x['id'] != 'dp700'], web_items)
        extra = next(x for x in certifications if x['id'] == 'dp700')
        official = 'https://learn.microsoft.com/en-us/'
        self.assertEqual(extra['url'], official + 'credentials/certifications/fabric-data-engineer-associate/')
        self.assertEqual(extra['preparationURL'], official + 'training/courses/dp-700t00')
        self.assertEqual(extra['studyGuideURL'], official + 'credentials/certifications/resources/study-guides/dp-700')
        self.assertEqual(extra['type'], 'paid')
        self.assertTrue(all(x['url'].startswith('https://') for x in certifications))
        self.assertEqual(len(self.index['careers']), 5)
        self.assertTrue(all(x['query'] for x in self.index['careers']))

    def test_all_ui_count_placeholders_preserved(self):
        for tag in self.index['locales']:
            for key, value in read(tag)['ui'].items():
                with self.subTest(tag=tag, key=key):
                    self.assertEqual(key.count('{n}'), value.count('{n}'))

    def test_input_blobs_checked_against_source_commit(self):
        ref = self.index['sourceCommit']
        for path, digest in self.index['sourceDigests'].items():
            data = subprocess.check_output(['git', 'show', f'{ref}:{path}'], cwd=BASE.parent)
            self.assertEqual(hashlib.sha256(data).hexdigest(), digest)

if __name__ == '__main__':
    unittest.main()
