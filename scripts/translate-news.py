import html
import json
import os
import pathlib
import re
import sys
from functools import lru_cache
from collections import Counter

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


PUBLICATION_ENTITY = re.compile(r'&(?:quot|#39|amp|lt|gt|apos);')
PUBLICATION_CONTROL = re.compile(r'[\x00-\x08\x0b\x0c\x0e-\x1f\u202a\u202b\u202d\u202e]')

def publication_text(value):
    if not isinstance(value, str):
        return value
    for _ in range(3):
        if not PUBLICATION_ENTITY.search(value):
            break
        value = PUBLICATION_ENTITY.sub(lambda m: html.unescape(m.group()), value)
    return value

def valid_value(value, limit):
    return (isinstance(value, str) and bool(value.strip())
            and not PUBLICATION_CONTROL.search(value)
            and not PUBLICATION_ENTITY.search(value)
            and len(value.encode('utf-16-le')) // 2 <= limit
            and not re.search(r'<[a-zA-Z/][^>]*>|(.{2,32})\1{5}', value))

def value_rejection(value, limit):
    if isinstance(value, str):
        if PUBLICATION_CONTROL.search(value):
            return 'control character'
        if PUBLICATION_ENTITY.search(value):
            return 'encoded entity'
    if not isinstance(value, str):
        return 'not-text'
    if not value.strip():
        return 'empty'
    length = len(value.encode('utf-16-le')) // 2
    if length > limit:
        return f'length={length} limit={limit}'
    if re.search(r'<[a-zA-Z/][^>]*>', value):
        return 'markup'
    if re.search(r'(.{2,32})\1{5}', value):
        return 'repetition'
    return 'unknown'


# Use the same token boundaries for source and translated text. Unicode \b
# is inconsistent when a Latin identifier touches CJK prose.
TECHNICAL_PATTERN = (
    r'CVE-\d{4}-\d{4,}|GHSA-[A-Za-z0-9-]+|CWE-\d+|\d{4}-\d\d-\d\d|'
    r'v?\d+(?:\.\d+){1,5}(?:[-+][A-Za-z0-9_.-]*[A-Za-z0-9])?(?!\.\d)|'
    r'b\d{4,}|Git rerere|Linux Next|llama\.cpp|SYCL'
)
IDENTIFIER = re.compile(r'(?<![A-Za-z0-9_])(?:' + TECHNICAL_PATTERN + r')(?![A-Za-z0-9_])')

def protected_tokens(literals):
    # Longest exact row-specific literals first; count complete tokens, not
    # a shorter version embedded inside a longer or changed version.
    pattern = '|'.join(re.escape(x) for x in sorted(filter(None, literals), key=lambda x: (-len(x), x)))
    return re.compile(r'(?<![A-Za-z0-9_])(' + (pattern + '|' if pattern else '') +
                      TECHNICAL_PATTERN + r')(?![A-Za-z0-9_])')

def token_delta(tokens, original, translated):
    expected = Counter(tokens.findall(original))
    actual = Counter(tokens.findall(translated))
    return expected - actual, actual - expected

def token_diagnostic(tokens, original, translated):
    missing, extra = token_delta(tokens, original, translated)
    return 'missing=' + json.dumps(dict(missing), ensure_ascii=True) + \
           ' unexpected=' + json.dumps(dict(extra), ensure_ascii=True)

def join_protected_chunks(chunks):
    # Translation engines may suppress surrounding whitespaces. Prevent
    # accidental ASCII word concatenation at a restored identifier boundary.
    result = ''
    previous_protected = False
    for value, protected in chunks:
        if result and value and (protected or previous_protected):
            if re.match(r'[A-Za-z0-9_]', result[-1]) and re.match(r'[A-Za-z0-9_]', value[0]):
                result += ' '
        result += value
        previous_protected = protected
    return result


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


@lru_cache(maxsize=1)
def english_to_vietnamese():
    # The normal FR -> EN -> VI pipeline already installs this model.
    import argostranslate.translate as tr
    langs = {lang.code: lang for lang in tr.get_installed_languages()}
    if not {'en', 'vi'} <= langs.keys():
        raise ValueError('Direct English to Vietnamese model unavailable')
    return langs['en'].get_translation(langs['vi'])


def translate_row(item, code, translate, translate_english=None):
    old = item.get('translations', {}).get(code, {})
    if not isinstance(old, dict):
        old = {}
    sections = item.get('sections', [])
    cached = old.get('sections') or []
    if not isinstance(cached, list) or len(cached) != len(sections):
        cached = []
    kind = (item.get('ids') or [''])[0].partition('-')[0]
    literals = {item['title']} if kind in ('job', 'post') else set()
    if kind == 'release':
        literals.add(item['source'].split('/')[-1])
    elif kind == 'job':
        literals.add(item['title'].partition(' · ')[2])
    if kind in ('release', 'post', 'job'):
        literals.add(item['source'])
    tokens = protected_tokens(literals)

    def preserves(original, translated):
        missing, extra = token_delta(tokens, original, translated)
        return not missing and not extra

    def render(text, engine=translate):
        stripped = text.strip()
        if tokens.fullmatch(stripped) or not any(ch.isalpha() for ch in text):
            return text

        def checked(value):
            result = publication_text(html.unescape(value)).strip()
            if not valid_value(result, 6000):
                raise ValueError('Invalid machine translation for ' + code + ': ' + value_rejection(result, 6000))
            return result

        protected = tokens.findall(text)
        if not protected:
            result = checked(engine(stripped))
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
                translated = checked(engine(masked))
                seen = sorted(marker_index(m) for m in marker.finditer(translated))
                if seen == list(range(len(mapping))):
                    repaired = marker.sub(lambda m: mapping[marker_index(m)], translated)
                    if preserves(stripped, repaired):
                        result = repaired
            except ValueError:
                pass
            if result is None:
                try:
                    direct = checked(engine(stripped))
                    if preserves(stripped, direct):
                        result = direct
                except ValueError:
                    pass
            if result is None:
                # Last resort: preserve original technical literals verbatim and translate
                # only the surrounding prose, in order. Never silently omit a clause.
                chunks = []
                for part in tokens.split(stripped):
                    if not part:
                        continue
                    if tokens.fullmatch(part):
                        chunks.append((part, True))
                    elif not any(ch.isalpha() for ch in part):
                        chunks.append((part, False))
                    else:
                        chunks.append((part[:len(part)-len(part.lstrip())]
                                       + checked(engine(part.strip()))
                                       + part[len(part.rstrip()):], False))
                result = join_protected_chunks(chunks).strip()
            if not preserves(stripped, result):
                raise ValueError('Technical identifiers lost in translation for ' + code + ': ' +
                                 token_diagnostic(tokens, stripped, result))
            result = checked(result)
        if not preserves(stripped, result):
            raise ValueError('Technical identifiers lost in translation for ' + code + ': ' +
                             token_diagnostic(tokens, stripped, result))
        return text[:len(text)-len(text.lstrip())] + result + text[len(text.rstrip()):]

    def split_phrase(text):
        # Split only at existing whitespace and never inside a protected literal.
        # Prefer clause boundaries near the middle; never discard punctuation.
        spans = [match.span() for match in tokens.finditer(text)]
        options = [match for match in re.finditer(r'\s+', text)
                   if 20 <= match.start() and match.end() <= len(text) - 20
                   and not any(a < match.start() < b or a < match.end() < b for a, b in spans)]
        if not options:
            return None
        middle = len(text) / 2
        clauses = [m for m in options if text[m.start()-1] in ';:,.!?。؟'
                   and abs(m.start() - middle) <= len(text) / 4]
        cut = min(clauses or options, key=lambda match: abs(match.start() - middle))
        return text[:cut.start()], text[cut.end():]

    def render_phrases(text, depth=0, engine=translate):
        # A bounded final retry on only the failed source segment. Preserve each
        # clause and recheck the complete field; never accept bad output or source fallback.
        try:
            return render(text, engine)
        except ValueError:
            if depth >= 3 or len(text.strip()) < 80:
                raise
            halves = split_phrase(text)
            if halves is None:
                raise
            result = ' '.join(render_phrases(part, depth + 1, engine) for part in halves)
            if not valid_value(result, 6000):
                raise ValueError('Invalid phrase translation for ' + code + ': ' + value_rejection(result, 6000))
            if not preserves(text, result):
                raise ValueError('Technical identifiers lost in phrase translation for ' + code + ': ' +
                                 token_diagnostic(tokens, text, result))
            return result

    def field(original, previous, limit, label):
        previous = publication_text(previous)
        if valid_value(previous, limit) and preserves(original, previous):
            return previous
        reason = "invalid output"
        # The briefing generator labels the original English excerpt explicitly.
        # Avoid running it through the French source model. Never strip rejected tags.
        marker = "Résumé officiel (en anglais) : "
        if (code == "vi" and kind == "GHSA" and label == "section 0 body"
                and translate_english is not None and original.count(marker) == 1):
            intro, quote = original.split(marker)
            if intro.strip() and quote.strip():
                try:
                    # Localize only the exact generator template, keeping both values.
                    template = re.fullmatch(
                        r"([A-Za-z0-9_@./+-]+) est un paquet de l’écosystème ([^,\n]{1,60}), "
                        r"utilisé comme dépendance par d’autres logiciels\.", intro.strip())
                    part = "intro"
                    if template:
                        package, ecosystem = template.groups()
                        prefix = (f"{package} là một gói trong hệ sinh thái {ecosystem}, "
                                  "được các phần mềm khác sử dụng làm phần phụ thuộc.")
                    else:
                        prefix = render_phrases(intro.strip())
                    # Never send inline code or the publisher's Markdown heading
                    # markers to the model. Translate the heading text as prose.
                    inline = r"`[^`]+`"
                    blocks = re.split(r"(" + inline + r"|#{1,6}(?=\s)| — )", quote.strip())
                    translated_blocks = []
                    for index, block in enumerate(blocks):
                        part = f"English block {index}"
                        if index % 2 or not block.strip():
                            translated_blocks.append(block)
                            continue
                        value = render_phrases(block.strip(), engine=translate_english)
                        translated_blocks.append(block[:len(block)-len(block.lstrip())] +
                                                 value + block[len(block.rstrip()):])
                    excerpt = ''.join(translated_blocks)
                    if re.findall(inline, excerpt) != re.findall(inline, quote):
                        raise ValueError("Inline code changed")
                except ValueError as exc:
                    raise ValueError(f'Invalid bilingual translation: {code}, {item.get("ids")}, {label}, {part}: {exc}') from exc
                combined = prefix + " Tóm tắt chính thức (bản gốc tiếng Anh): " + excerpt
                if not valid_value(combined, limit):
                    raise ValueError("Invalid bilingual segment: " + value_rejection(combined, limit))
                if not preserves(original, combined):
                    raise ValueError("Technical identifiers lost in bilingual segment: " +
                                     token_diagnostic(tokens, original, combined))
                return combined
        try:
            result = render(original)
            if valid_value(result, limit) and preserves(original, result):
                return result
            reason = value_rejection(result, limit) if not valid_value(result, limit) else token_diagnostic(tokens, original, result)
        except ValueError as exc:
            reason = str(exc)
        # Retry complete sentences only. The reconstructed WHOLE field must
        # still pass identical identifier counts, not merely each sentence.
        sentences = re.split(r'(?<=[.!?。؟])\s+(?=[A-ZÀ-ÖØ-Þ])', original.strip())
        if len(sentences) > 1:
            try:
                result = ' '.join(render(sentence) for sentence in sentences)
                if valid_value(result, limit) and preserves(original, result):
                    return result
                reason = value_rejection(result, limit) if not valid_value(result, limit) else token_diagnostic(tokens, original, result)
            except ValueError as exc:
                reason = str(exc)
        # The engine may reject a long sentence even with all identifiers intact.
        # Retry its clauses, reusing cached successful engine calls and unchanged prior fields.
        try:
            result = ' '.join(render_phrases(sentence) for sentence in sentences)
            if valid_value(result, limit) and preserves(original, result):
                return result
            reason = value_rejection(result, limit) if not valid_value(result, limit) else token_diagnostic(tokens, original, result)
        except ValueError as exc:
            reason = str(exc)
        raise ValueError(f'Invalid translation: {code}, {item.get("ids")}, {label}: {reason}')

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


def recovery_rows(path, data):
    if not path.is_file():
        return None
    try:
        artifact = json.loads(path.read_text(encoding='utf-8'))
    except (OSError, ValueError):
        return None
    if not isinstance(artifact, dict) or artifact.get('generatedAt') != data['generatedAt']:
        return None
    rows = artifact.get('rows')
    return rows if isinstance(rows, list) and len(rows) == len(data['items']) else None


def with_recovery(item, code, row):
    if not isinstance(row, dict):
        return item
    return dict(item, translations={**item.get('translations', {}), code: row})


if __name__ == '__main__':
    if len(sys.argv) not in (2, 3) or (len(sys.argv) == 3 and sys.argv[2] != '--check-existing'):
        raise ValueError('Usage: translate-news.py locale [--check-existing]')
    code = sys.argv[1]
    if code not in JOB_TITLE:
        raise ValueError('Unexpected locale')
    data = json.loads(pathlib.Path('daily-briefing.json').read_text(encoding='utf-8'))
    path = pathlib.Path('news-' + code + '.json')
    existing = recovery_rows(path, data)

    if len(sys.argv) == 3:
        if existing is None:
            sys.exit(1)

        def no_translation(text):
            raise ValueError('Translation required')

        try:
            rows = [translate_row(with_recovery(item, code, row), code, no_translation)
                    for item, row in zip(data['items'], existing)]
        except (ValueError, TypeError, KeyError) as exc:
            print('Existing translation requires repair:', exc, file=sys.stderr)
            sys.exit(1)
        if rows != existing:
            # no_translation above guarantees no model call. Recheck all fields
            # before saving only the canonicalized, publication-safe cache.
            for item, row in zip(data['items'], rows):
                if translate_row(with_recovery(item, code, row), code, no_translation) != row:
                    sys.exit(1)
            path.write_text(json.dumps({'generatedAt': data['generatedAt'], 'rows': rows},
                                       ensure_ascii=False), encoding='utf-8')
            print("Canonicalized cached fields for publication:", code)
        print('Reused verified artifact:', code, len(rows), 'rows')
        sys.exit(0)

    @lru_cache(maxsize=512)
    def translate(text):
        return translation_engine(code).translate(text)

    @lru_cache(maxsize=128)
    def translate_english(text):
        return english_to_vietnamese().translate(text)

    rows = [translate_row(with_recovery(item, code, existing[i] if existing is not None else None),
                          code, translate, translate_english)
            for i, item in enumerate(data['items'])]
    path.write_text(json.dumps({'generatedAt': data['generatedAt'], 'rows': rows},
                               ensure_ascii=False), encoding='utf-8')
