#!/usr/bin/env python3
"""Extract the reviewed iOS copy tables into shared/i18n/vekaid-shell.json.

The iOS Swift tables stay the source of truth: this script reads them, never edits them, so
Android shows the same reviewed wording in the same 16 languages (no machine translation).
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "ios-native/Sources/VEKAIDNative"
LOCALES = ["fr", "en", "ar", "de", "es", "hi", "id", "it", "ja", "ko", "nl", "pt", "ru", "tr", "vi", "zh-Hans"]
STRING = re.compile(r'"((?:[^"\\]|\\.)*)"')


def unescape(value):
    return re.sub(r'\\u\{([0-9A-Fa-f]+)\}', lambda m: chr(int(m.group(1), 16)), value).replace('\\"', '"').replace("\\\\", "\\")


def block(text, start):
    """The bracketed literal that opens at `start` (index of '[')."""
    depth, i, in_string = 0, start, False
    while i < len(text):
        c = text[i]
        if in_string:
            if c == "\\":
                i += 2
                continue
            if c == '"':
                in_string = False
        elif c == '"':
            in_string = True
        elif c == "[":
            depth += 1
        elif c == "]":
            depth -= 1
            if depth == 0:
                return text[start:i + 1]
        i += 1
    raise ValueError("unterminated literal")


def rows(text, anchor):
    """{locale: [strings]} from `"code": [ ... ]` entries after `anchor`."""
    out = {}
    base = text.index(anchor)
    for locale in LOCALES:
        m = re.compile(r'"%s":\s*\[' % re.escape(locale)).search(text, base)
        if m:
            out[locale] = [unescape(s) for s in STRING.findall(block(text, m.end() - 1))]
    return out


def main():
    shell = (SRC / "NativeShellLocale.swift").read_text()
    french = [unescape(s) for s in STRING.findall(block(shell, shell.index("private static let french = [") + len("private static let french = ")))]
    dock_rows = rows(shell, "private static let copy")
    dock_rows["fr"] = french
    dock_keys = ["dock_home", "dock_work", "dock_academy", "dock_intel", "dock_you"]

    onboarding = rows((SRC / "NativeOnboarding.swift").read_text(), "private static let labels")
    onboarding_keys = ["onboarding_headline", "onboarding_description", "onboarding_explore", "onboarding_choose",
                       "onboarding_question", "onboarding_optional", "onboarding_skip", "onboarding_back",
                       "goal_skills", "goal_cybersecurity", "goal_projects", "goal_computer", "goal_agents", "goal_news"]

    commerce_text = (SRC / "NativeCommerceCopy.swift").read_text()
    keys = re.findall(r"case ([^\n]+)", commerce_text.split("enum Key")[1].split("}")[0])
    commerce_keys = [k.strip() for line in keys for k in line.split(",")]
    commerce = {}
    for locale in LOCALES:
        name = {"zh-Hans": "zhHans"}.get(locale, locale.replace("-", "_"))
        m = re.search(r"private static let %s: \[Key: String\] = \[" % re.escape(name), commerce_text)
        body = block(commerce_text, m.end() - 1)
        commerce[locale] = {k: unescape(v) for k, v in re.findall(r'\.(\w+): "((?:[^"\\]|\\.)*)"', body)}

    out = {}
    for locale in LOCALES:
        entry = {}
        entry.update(dict(zip(dock_keys, dock_rows[locale][:5])))
        entry.update(dict(zip(onboarding_keys, onboarding[locale])))
        entry.update({"commerce_" + re.sub(r"(?<!^)([A-Z])", r"_\1", k).lower(): commerce[locale][k] for k in commerce_keys})
        missing = [k for k, v in entry.items() if not v.strip()]
        expected = len(dock_keys) + len(onboarding_keys) + len(commerce_keys)
        if missing or len(entry) != expected:
            sys.exit(f"{locale}: incomplete ({len(entry)}/{expected}) {missing}")
        out[locale] = entry
    target = ROOT / "shared/i18n/vekaid-shell.json"
    target.write_text(json.dumps({"source": "ios-native Swift copy tables (reviewed)", "locales": out},
                                 ensure_ascii=False, indent=1, sort_keys=True) + "\n")
    print(f"{target.relative_to(ROOT)}: {len(out)} locales x {expected} keys")


if __name__ == "__main__":
    main()
