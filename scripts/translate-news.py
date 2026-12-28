import html
import json
import os
import pathlib
import re
import sys
from functools import lru_cache

# Use Argos' supported ONNX detector rather than legacy Stanza checkpoints.
os.environ['ARGOS_CHUNK_TYPE'] = 'MINISBD'
os.environ['TORCH_FORCE_WEIGHTS_ONLY_LOAD'] = '1'

JOB_TITLE = {
    'en': 'Job title', 'de': 'Stellenbezeichnung', 'zh-Hans': '职位', 'es': 'Puesto',
    'it': 'Posizione', 'pt': 'Vaga', 'ja': '募集職種', 'ko': '채용 직무',
    'ar': 'المسمى الوظيفي', 'ru': 'Вакансия', 'hi': 'पद', 'tr': 'İş ilanı',
    'vi': 'Vị trí tuyển dụng', 'nl': 'Functie', 'id': 'Posisi',
}
IDENTIFIER = re.compile(
    r'\b(?:CVE-\d{4}-\d{4,}|GHSA-[\w-]+|CWE-\d+|\d{4}-\d\d-\d\d|'
    r'v?\d+(?:\.\d+){1,5}(?:[-+][\w.-]*\w)?|b\d{4,}|Git rerere|Linux Next|llama\.cpp|SYCL)\b'
)


@lru_cache(maxsize=1)
def translation_engine(code):
    import argostranslate.package as pkg
    import argostranslate.translate as tr
    target = 'zh' if code == 'zh-Hans' else code
    pkg.update_package_index()
    available = pkg.get_available_packages()

    def install(a, b):
        package = next((p for p in available if p.from_code == a and p.to_code == b), None)
        if not package:
            return False
        pkg.install_from_path(package.download())
        return True

    if not install('fr', target) and not (install('fr', 'en') and install('en', target)):
        raise ValueError('Missing translation model for ' + target)
    langs = {x.code: x for x in tr.get_installed_languages()}
    return langs['fr'].get_translation(langs[target])


def translate_row(item, code, translate):
    old = item.get('translations', {}).get(code, {})
    sections = item.get('sections', [])
    cached = old.get('sections') or []
    if len(cached) != len(sections):
        cached = []
    kind = (item.get('ids') or [''])[0].partition('-')[0]
    literals = {item['title']} if kind in ('job', 'release', 'post') else set()
    if kind == 'release':
        literals.update(item['title'].split(' · '))
    elif kind == 'job':
        literals.add(item['title'].partition(' · ')[2])
    if kind in ('release', 'post', 'job'):
        literals.add(item['source'])
    pattern = '|'.join(re.escape(x) for x in sorted(filter(None, literals), key=len, reverse=True))
    tokens = re.compile('(' + (pattern + '|' if pattern else '') + IDENTIFIER.pattern + ')')

    def render(text):
        parts = tokens.split(text)
        for i in range(0, len(parts), 2):
            part = parts[i]
            if any(ch.isalpha() for ch in part):
                result = html.unescape(translate(part.strip())).strip()
                if not result or re.search(r'<[a-zA-Z/][^>]*>|(.{2,32})\1{5}', result):
                    raise ValueError('Invalid machine translation for ' + code)
                parts[i] = part[:len(part)-len(part.lstrip())] + result + part[len(part.rstrip()):]
        return ''.join(parts)

    row = {k: old.get(k) or render(item[k]) for k in ('title', 'summary', 'category')}
    row['sections'] = []
    for i, section in enumerate(sections):
        previous = cached[i] if cached else {}
        heading = JOB_TITLE[code] if section['heading'] == 'Poste' else previous.get('heading') or render(section['heading'])
        row['sections'].append({'heading': heading, 'body': previous.get('body') or render(section['body'])})
    return row


if __name__ == '__main__':
    code = sys.argv[1]
    if code not in JOB_TITLE:
        raise ValueError('Unexpected locale')
    data = json.loads(pathlib.Path('daily-briefing.json').read_text(encoding='utf-8'))

    @lru_cache(maxsize=512)
    def translate(text):
        return translation_engine(code).translate(text)

    rows = [translate_row(x, code, translate) for x in data['items']]
    pathlib.Path('news-' + code + '.json').write_text(
        json.dumps({'generatedAt': data['generatedAt'], 'rows': rows}, ensure_ascii=False), encoding='utf-8')
