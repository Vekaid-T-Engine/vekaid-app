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
# Standard editorial labels are deterministic rather than machine-generated.
EDITORIAL_HEADINGS = {
  "en": [
    "Background",
    "What actually changes",
    "Technical terms",
    "Practical impact",
    "Accessible example",
    "Key points and limits"
  ],
  "de": [
    "Hintergrund",
    "Was sich konkret ändert",
    "Fachbegriffe",
    "Praktische Auswirkungen",
    "Verständliches Beispiel",
    "Fazit und Grenzen"
  ],
  "zh-Hans": [
    "背景",
    "实际变化",
    "技术术语",
    "实际影响",
    "易懂示例",
    "要点与局限"
  ],
  "es": [
    "Contexto",
    "Qué cambia realmente",
    "Términos técnicos",
    "Impacto práctico",
    "Ejemplo accesible",
    "Conclusiones y límites"
  ],
  "it": [
    "Contesto",
    "Cosa cambia realmente",
    "Termini tecnici",
    "Impatto pratico",
    "Esempio accessibile",
    "Punti chiave e limiti"
  ],
  "pt": [
    "Contexto",
    "O que realmente muda",
    "Termos técnicos",
    "Impacto prático",
    "Exemplo acessível",
    "Pontos principais e limites"
  ],
  "ja": [
    "背景",
    "実際の変更点",
    "技術用語",
    "具体的な影響",
    "わかりやすい例",
    "要点と限界"
  ],
  "ko": [
    "배경",
    "실제 변경 사항",
    "기술 용어",
    "실질적인 영향",
    "쉬운 예시",
    "핵심 내용과 한계"
  ],
  "ar": [
    "السياق",
    "ما الذي يتغير فعليًا",
    "المصطلحات التقنية",
    "الأثر العملي",
    "مثال مبسط",
    "الخلاصة والحدود"
  ],
  "ru": [
    "Контекст",
    "Что действительно меняется",
    "Технические термины",
    "Практическое влияние",
    "Понятный пример",
    "Главное и ограничения"
  ],
  "hi": [
    "संदर्भ",
    "वास्तव में क्या बदलता है",
    "तकनीकी शब्द",
    "व्यावहारिक प्रभाव",
    "सरल उदाहरण",
    "मुख्य बातें और सीमाएँ"
  ],
  "tr": [
    "Bağlam",
    "Gerçekte ne değişiyor",
    "Teknik terimler",
    "Pratik etki",
    "Anlaşılır örnek",
    "Önemli noktalar ve sınırlar"
  ],
  "vi": [
    "Bối cảnh",
    "Điều thực sự thay đổi",
    "Thuật ngữ kỹ thuật",
    "Tác động thực tế",
    "Ví dụ dễ hiểu",
    "Điểm chính và giới hạn"
  ],
  "nl": [
    "Context",
    "Wat er echt verandert",
    "Technische termen",
    "Praktische impact",
    "Begrijpelijk voorbeeld",
    "Kernpunten en beperkingen"
  ],
  "id": [
    "Konteks",
    "Apa yang benar-benar berubah",
    "Istilah teknis",
    "Dampak praktis",
    "Contoh yang mudah dipahami",
    "Poin penting dan batasan"
  ]
}
EDITORIAL_KEYS = ('Contexte', 'Ce qui change réellement', 'Termes techniques',
                  'Impact concret', 'Exemple accessible', 'À retenir et limites')


def valid_value(value, limit):
    return (isinstance(value, str) and bool(value.strip())
            and len(value.encode('utf-16-le')) // 2 <= limit
            and not re.search(r'<[a-zA-Z/][^>]*>|(.{2,32})\1{5}', value))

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

    from collections import Counter

    def preserves(original, translated):
        # CJK characters are Unicode word characters. A translated token immediately
        # next to Chinese/Japanese text must not be mistaken for a missing identifier.
        expected = Counter(tokens.findall(original))
        if not expected:
            return True
        alternatives = '|'.join(re.escape(x) for x in sorted(expected, key=len, reverse=True))
        exact = re.compile(r'(?<![A-Za-z0-9_])(' + alternatives + r')(?![A-Za-z0-9_])')
        return Counter(exact.findall(translated)) == expected

    def render(text):
        stripped = text.strip()
        if tokens.fullmatch(stripped) or not any(ch.isalpha() for ch in text):
            return text

        def checked(value):
            result = html.unescape(value).strip()
            if not valid_value(result, 6000):
                raise ValueError('Invalid machine translation for ' + code)
            return result

        protected = tokens.findall(text)
        if not protected:
            result = checked(translate(stripped))
        else:
            mapping = []
            def substitute(match):
                mapping.append(match.group(0))
                return 'VKI%04dTOKEN' % (len(mapping) - 1)
            masked = tokens.sub(substitute, stripped)
            # Some engines insert spaces or use full-width digits inside markers.
            marker = re.compile(r'V\s*K\s*I\s*([0-9０-９](?:\s*[0-9０-９]){3})\s*T\s*O\s*K\s*E\s*N', re.I)
            def marker_index(match):
                return int(re.sub(r'\s+', '', match.group(1)))
            result = None
            try:
                translated = checked(translate(masked))
                seen = sorted(marker_index(m) for m in marker.finditer(translated))
                if seen == list(range(len(mapping))):
                    repaired = marker.sub(lambda m: mapping[marker_index(m)], translated)
                    if preserves(stripped, repaired):
                        result = repaired
            except ValueError:
                pass
            if result is None:
                try:
                    direct = checked(translate(stripped))
                    if preserves(stripped, direct):
                        result = direct
                except ValueError:
                    pass
            if result is None:
                # Last resort: preserve original technical literals verbatim and translate
                # only the surrounding prose, in order. Never silently omit a clause.
                chunks = []
                for part in tokens.split(stripped):
                    if not part or tokens.fullmatch(part) or not any(ch.isalpha() for ch in part):
                        chunks.append(part)
                    else:
                        chunks.append(part[:len(part)-len(part.lstrip())]
                                      + checked(translate(part.strip()))
                                      + part[len(part.rstrip()):])
                result = ''.join(chunks).strip()
            if not preserves(stripped, result):
                raise ValueError('Technical identifiers lost in translation for ' + code)
            result = checked(result)
        return text[:len(text)-len(text.lstrip())] + result + text[len(text.rstrip()):]

    def field(original, previous, limit, label):
        if valid_value(previous, limit) and preserves(original, previous):
            return previous
        try:
            result = render(original)
            if valid_value(result, limit) and preserves(original, result):
                return result
        except ValueError:
            pass
        # A long paragraph may fail as a single translation. Retry only by complete
        # sentences, preserving every sentence and the same technical-token checks.
        sentences = re.split(r'(?<=[.!?。؟])\s+(?=[A-ZÀ-ÖØ-Þ])', original.strip())
        if len(sentences) > 1:
            result = ' '.join(render(sentence) for sentence in sentences)
            if valid_value(result, limit):
                return result
        raise ValueError(f'Invalid translation: {code}, {item.get("ids")}, {label}')

    row = {k: field(item[k], old.get(k), 6000 if k == 'summary' else 2048, k)
           for k in ('title', 'summary', 'category')}
    row['sections'] = []
    for i, section in enumerate(sections):
        previous = cached[i] if cached and isinstance(cached[i], dict) else {}
        if section['heading'] == 'Poste':
            heading = JOB_TITLE[code]
        elif section['heading'] in EDITORIAL_KEYS:
            heading = EDITORIAL_HEADINGS[code][EDITORIAL_KEYS.index(section['heading'])]
        else:
            heading = field(section['heading'], previous.get('heading'), 200, f'section {i} heading')
        row['sections'].append({'heading': heading,
                                'body': field(section['body'], previous.get('body'), 6000, f'section {i} body')})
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
