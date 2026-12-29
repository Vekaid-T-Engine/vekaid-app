"""Offline regression checks for the failed Turkish job heading in run 52324177447."""
import runpy
import unittest
from pathlib import Path

module = runpy.run_path(str(Path(__file__).resolve().parents[1] / 'scripts/translate-news.py'))
row = module['translate_row']


class TranslationTests(unittest.TestCase):
    def setUp(self):
        self.item = dict(title='GitLab · Solutions Architect (SMB)', source='GitLab', ids=['job-gitlab-1'],
                         category='Emploi', summary='GitLab recrute le 2026-12-24.',
                         sections=[dict(heading='Poste', body='Version v26.8.79.8-lts et CVE-2026-1234.')])

    def test_literal_ids_and_safe_headings(self):
        self.assertEqual(len(module['JOB_TITLE']), 15)
        for code in module['JOB_TITLE']:
            local = row(self.item, code, lambda text: 'Post ' * 256 if text == 'Poste' else text.upper())
            self.assertEqual(local['title'], self.item['title'])
            self.assertEqual(local['summary'], 'GitLab RECRUTE LE 2026-12-24.')
            self.assertEqual(local['sections'][0]['body'], 'VERSION v26.8.79.8-lts ET CVE-2026-1234.')
            self.assertLess(len(local['sections'][0]['heading']), 200)

    def test_sentence_context_and_identifier_preservation(self):
        calls = []
        def translator(text):
            calls.append(text)
            return text.upper()
        local = row(self.item, 'en', translator)
        self.assertTrue(any('recrute le' in text and 'VKI' in text for text in calls))
        self.assertEqual(local['summary'], 'GitLab RECRUTE LE 2026-12-24.')
        self.assertFalse(any(text == 'recrute le' for text in calls))

    def test_skip_complete_translations_and_reject_bad_output(self):
        local = row(self.item, 'tr', str.upper)
        self.assertEqual(local['sections'][0]['heading'], 'İş ilanı')
        self.assertEqual(row(dict(self.item, translations={'tr': local}), 'tr', self.fail), local)
        for text in ('Post ' * 256, '<br clear=all>', ''):
            with self.assertRaises(ValueError):
                row(self.item, 'tr', lambda _: text)


if __name__ == '__main__':
    unittest.main()
