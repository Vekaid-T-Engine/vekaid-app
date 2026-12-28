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

    work = rows(shell, "private static let workCopy")
    home = rows(shell, "private static let homeCopy")
    work_keys = ["mission_new", "mission_title", "mission_add", "mission_limit", "mission_title_limit",
                 "missions", "mission_filter", "mission_all", "mission_active", "mission_done", "mission_empty",
                 "mission_no_match", "storage_protected", "mission_search"]
    editor = (SRC / "NativeMissionEditorCopy.swift").read_text()
    editing = {k: v.split("|") for k, v in re.findall(r'"([\w-]+)": "([^"]+)"', editor)}
    editing["fr"] = re.search(r'private static let french = "([^"]+)"', editor).group(1).split("|")
    brief = json.loads((SRC / "BriefingResources/briefing-labels.json").read_text())
    brief_keys = {"reload": "Recharger", "offline": "Connexion indisponible.", "old": "Édition ancienne",
                  "invalid": "Édition invalide ou trop volumineuse ; la dernière édition valide est conservée.",
                  "edition": "Édition du", "local": "Copie locale", "source": "Source", "synced": "Synchronisée",
                  "checking": "Vérification des mises à jour…", "fallback": "Article en français : traduction non disponible",
                  "cache_error": "Édition validée, mais la copie locale n’a pas pu être enregistrée."}
    academy_keys = {"search": "Rechercher une compétence", "practice": "Pratiquer", "close": "Fermer",
                    "study": "Commencer une révision", "discover": "Explorer les cours", "daily": "Session quotidienne",
                    "studied": "Déjà étudiée", "again": "À revoir aujourd’hui.", "progress": "Progression",
                    "save_error": "Enregistrement impossible. Réessaie."}
    extra_labels = (SRC / "AcademyNativeLabels.swift").read_text()
    academy_labels = rows(extra_labels, "private static let rows")
    academy_labels["fr"] = STRING.findall(block(extra_labels, extra_labels.index("[", extra_labels.index("static let keys"))))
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
        entry.update(dict(zip(onboarding_keys, onboarding[locale], strict=True)))
        entry.update(dict(zip(work_keys, work[locale], strict=True)))
        for index, key in {5: "today", 9: "open_academy", 11: "read_briefing", 13: "active_missions",
                           14: "storage_unavailable"}.items():
            entry[key] = dock_rows[locale][index]
        for index, key in {0: "next_action", 2: "start_mission", 4: "resume_mission", 6: "briefing_info"}.items():
            entry[key] = home[locale][index]
        for index, key in {2: "outcome", 8: "evidence", 12: "save_failed", 13: "details", 14: "save"}.items():
            entry["mission_" + key] = editing[locale][index]
        entry.update({"brief_" + key: (source if locale == "fr" else brief[locale][source]) for key, source in brief_keys.items()})
        labels = json.loads((SRC / f"AcademyResources/Academy-{locale}.json").read_text())["ui"]
        entry.update({"study_" + key: labels[source] for key, source in academy_keys.items()})
        entry["study_empty"] = academy_labels[locale][1]
        entry["study_fr"] = academy_labels[locale][7]
        entry.update({"commerce_" + re.sub(r"(?<!^)([A-Z])", r"_\1", k).lower(): commerce[locale][k] for k in commerce_keys})
        missing = [k for k, v in entry.items() if not v.strip()]
        expected = len(dock_keys) + len(onboarding_keys) + len(commerce_keys) + len(work_keys) + 16 + len(brief_keys) + len(academy_keys)
        if missing or len(entry) != expected:
            sys.exit(f"{locale}: incomplete ({len(entry)}/{expected}) {missing}")
        out[locale] = entry
    target = ROOT / "shared/i18n/vekaid-shell.json"
    target.write_text(json.dumps({"source": "ios-native Swift copy tables (reviewed)", "locales": out},
                                 ensure_ascii=False, indent=1, sort_keys=True) + "\n")
    print(f"{target.relative_to(ROOT)}: {len(out)} locales x {expected} keys")


if __name__ == "__main__":
    main()
