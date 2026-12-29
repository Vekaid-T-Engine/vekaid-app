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
    literals = {item['title']} if kind in ('job', 'post') else set()
    if kind == 'release':
        literals.add(item['source'].split('/')[-1])
    elif kind == 'job':
        literals.add(item['title'].partition(' · ')[2])
    if kind in ('release', 'post', 'job'):
        literals.add(item['source'])
    pattern = '|'.join(re.escape(x) for x in sorted(filter(None, literals), key=len, reverse=True))
    tokens = re.compile('(' + (pattern + '|' if pattern else '') + IDENTIFIER.pattern + ')')

    def render(text):
        # Preserve technical literals without translating fragments of a sentence separately.
        # Fragmented translation produced strings such as "increase response time" instead
        # of "measure response time", and sometimes discarded the entire context.
        if tokens.fullmatch(text.strip()):
            return text
        protected = tokens.findall(text)
        if not any(ch.isalpha() for ch in text):
            return text
        def checked(value):
            result = html.unescape(value).strip()
            if not result or re.search(r'<[a-zA-Z/][^>]*>|(.{2,32})\1{5}', result):
                raise ValueError('Invalid machine translation for ' + code)
            return result
        # Keep the sentence intact and protect tokens with indexed placeholders.
        if protected:
            mapping = []
            def substitute(match):
                mapping.append(match.group(0))
                return 'VKI%04dTOKEN' % (len(mapping) - 1)
            masked = tokens.sub(substitute, text)
            # Chinese models may separate Latin characters with spaces or use full-width
            # digits. Do not normalize the translated prose itself, only the marker.
            import unicodedata
            from collections import Counter
            marker = re.compile(r'V\s*K\s*I\s*([0-9０-９](?:\s*[0-9０-９]){3})\s*T\s*O\s*K\s*E\s*N', re.I)
            alternate = re.compile(r'[\[［]\s*([0-9０-９](?:\s*[0-9０-９]){3})\s*[\]］]')
            def restore(value, pattern):
                def index(match):
                    return int(unicodedata.normalize('NFKC', re.sub(r'\s+', '', match.group(1))))
                if sorted(index(m) for m in pattern.finditer(value)) != list(range(len(mapping))):
                    return None
                return pattern.sub(lambda m: mapping[index(m)], value)

            result = restore(checked(translate(masked.strip())), marker)
            if result is None:
                # A second placeholder format keeps the sentence intact.
                iterator = iter(range(len(mapping)))
                bracketed = tokens.sub(lambda _: '[%04d]' % next(iterator), text)
                result = restore(checked(translate(bracketed.strip())), alternate)
            if result is None:
                # Raw sentence retry: use ASCII-specific boundaries, because a
                # Chinese word adjacent to an identifier is not a Python word boundary.
                raw = checked(translate(text.strip()))
                expected = Counter(protected)
                if all(len(re.findall(r'(?<![A-Za-z0-9_])' + re.escape(token) + r'(?![A-Za-z0-9_])', raw)) == count
                       for token, count in expected.items()):
                    result = raw
                else:
                    # Fail closed rather than publish an inaccurate technical translation.
                    raise ValueError('Technical identifiers lost in translation for ' + code)
        else:
            result = checked(translate(text.strip()))
        return text[:len(text)-len(text.lstrip())] + result + text[len(text.rstrip()):]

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
