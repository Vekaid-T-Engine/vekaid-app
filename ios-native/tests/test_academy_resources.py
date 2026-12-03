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

    def test_certifications_and_careers_are_real_mirrors(self):
        self.assertEqual(len(self.index['certifications']), 38)
        self.assertEqual(len(self.index['careers']), 5)
        self.assertTrue(all(x['url'].startswith('https://') for x in self.index['certifications']))
        self.assertEqual(len({x['id'] for x in self.index['certifications']}), 38)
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
