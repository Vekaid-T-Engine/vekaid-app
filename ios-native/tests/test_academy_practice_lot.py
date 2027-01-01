#!/usr/bin/env python3
"""Validate the Academy practice packs against the native loader contract.

Standard library only. This mirrors the guards in AcademyPracticeBank.swift:
unique IDs in 1000..9999, unique questions, domains with at least 8 questions,
identical domain/ID order in French and English, and at most 951 questions.
It also pins the 12-week lot IDs 7000..7023 added for VEKAID Native.
"""
import json
import pathlib
import sys
import unicodedata

ROOT = pathlib.Path(__file__).resolve().parents[2]
RESOURCES = ROOT / "ios-native/Sources/VEKAIDNative/AcademyResources"
LOT_IDS = list(range(7000, 7024))
FIELDS = ("topic", "title", "question", "correct", "incorrect",
          "explanation", "practice", "source")


def load_pack(name, resources=RESOURCES):
    with open(resources / name, encoding="utf-8") as handle:
        return json.load(handle)


def normalised(text):
    return unicodedata.normalize("NFC", text).strip().lower()


def validate(packs):
    errors = []
    by_language = {}
    for pack in packs:
        if pack.get("schema") != 1:
            errors.append("practice pack schema must be 1")
        for language, domains in pack.get("languages", {}).items():
            by_language.setdefault(language, []).extend(domains)
    if set(by_language) != {"fr", "en"}:
        errors.append(f"expected fr/en packs, got {sorted(by_language)}")
        return errors
    orders = {}
    for language, domains in by_language.items():
        domain_ids = [domain["id"] for domain in domains]
        if len(set(domain_ids)) != len(domain_ids):
            errors.append(f"{language}: duplicate domain id")
        questions = [q for domain in domains for q in domain["questions"]]
        ids = [q["id"] for q in questions]
        orders[language] = [(d["id"], tuple(q["id"] for q in d["questions"]))
                            for d in domains]
        if len(ids) > 951:
            errors.append(f"{language}: {len(ids)} questions exceeds 951")
        if len(set(ids)) != len(ids):
            errors.append(f"{language}: duplicate question id")
        texts = [normalised(q["question"]) for q in questions]
        if len(set(texts)) != len(texts):
            errors.append(f"{language}: duplicate question text")
        for domain in domains:
            if not domain["id"] or not domain["labelKey"]:
                errors.append(f"{language}: empty domain id/labelKey")
            if len(domain["questions"]) < 8:
                errors.append(f"{language}/{domain['id']}: fewer than 8 questions")
            for question in domain["questions"]:
                if not 1000 <= question["id"] < 10000:
                    errors.append(f"{language}: id out of range {question['id']}")
                for field in FIELDS:
                    if not str(question.get(field, "")).strip():
                        errors.append(
                            f"{language}/{question['id']}: empty {field}")
                if normalised(question["correct"]) == normalised(
                        question["incorrect"]):
                    errors.append(
                        f"{language}/{question['id']}: correct equals incorrect")
                if question.get("reference") is not None and not str(
                        question["reference"]).startswith("https://"):
                    errors.append(
                        f"{language}/{question['id']}: non-HTTPS reference")
        missing = [i for i in LOT_IDS if i not in set(ids)]
        if missing:
            errors.append(f"{language}: missing 12-week lot ids {missing}")
    if orders["fr"] != orders["en"]:
        errors.append("fr/en domain or question order differs")
    return errors


def main():
    resources = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else RESOURCES
    packs = [load_pack("Academy-practice-v1.json", resources),
             load_pack("Academy-practice-v2.json", resources)]
    errors = validate(packs)
    counts = {language: sum(len(d["questions"]) for d in domains)
              for pack in packs
              for language, domains in pack["languages"].items()}
    # counts above double-count languages across packs; recompute plainly.
    counts = {}
    for pack in packs:
        for language, domains in pack["languages"].items():
            counts[language] = counts.get(language, 0) + sum(
                len(d["questions"]) for d in domains)
    print(f"Academy practice questions: {counts}")
    if errors:
        for error in errors:
            print(f"FAIL: {error}")
        return 1
    print("PASS: Academy practice contract, including lot 7000-7023")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
