#!/usr/bin/env python3
"""Publish only named screenshots from VEKAID's own successful Simulator journeys."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import struct
import zlib

CAPTURES = frozenset({
    "01-Accueil", "02-Travail", "03-Academie", "04-Live", "05-Profil",
    "21-Registre-GitHub-hors-ligne",
    "22-Onboarding-Premiere-Ouverture",
    "06-GitHub-via-recherche", "07-Recherche-apres-lancement", "08-Registre-preuves-Git",
    "09-Release-et-Decouverte", "10-Rapport-Windows-hors-ligne", "11-Veille-Sources",
    "12-Sessions-Claude", "13-Import-Missions-Atlas", "14-Release-via-recherche",
    "15-Academy-Parcours-Cloud", "16-Travail-Detail-Arabe", "17-Certification-Cours-Associe",
    "SecurityCenter-SimplifiedChinese", "Live-no-invitation-zh-Hans",
    "Vek-companion-today-fr-reduced-motion",
    # Refinement lots (8 December 2026): same states before and after each visual change.
    "23-Studio", "25-Accueil-Milieu", "26-Accueil-Fin", "27-Academie-Defilement",
    "28-Accueil-Arabe", "29-Accueil-Texte-Accessible", "30-Veille-Anglais", "31-Veille-Langue-App",
    # Commercial rectification P0 (13 December 2026): welcome, sign-in, account, Premium, privacy.
    "40-Accueil-Premium", "41-Connexion", "42-Compte-Invite", "43-Premium-Offres",
    "44-Confidentialite", "45-Connexion-Arabe", "46-Compte-Email",
    "32-Accueil-fr", "32-Accueil-en", "32-Accueil-ar", "32-Accueil-de", "32-Accueil-es", "32-Accueil-hi", "32-Accueil-id", "32-Accueil-it", "32-Accueil-ja", "32-Accueil-ko", "32-Accueil-nl", "32-Accueil-pt", "32-Accueil-ru", "32-Accueil-tr", "32-Accueil-vi", "32-Accueil-zh-Hans",
})
PNG = b"\x89PNG\r\n\x1a\n"
LIMIT = 16 * 1024 * 1024


def dimensions(payload):
    """Check PNG chunk sizes and CRCs; no partial or manually reconstructed image."""
    if not payload.startswith(PNG) or len(payload) > LIMIT:
        raise ValueError("invalid PNG signature or size")
    cursor, size, found_data = len(PNG), None, False
    while cursor + 12 <= len(payload):
        count, = struct.unpack_from(">I", payload, cursor)
        end = cursor + 8 + count
        if end + 4 > len(payload):
            raise ValueError("truncated PNG chunk")
        kind = payload[cursor + 4:cursor + 8]
        if zlib.crc32(payload[cursor + 4:end]) != struct.unpack_from(">I", payload, end)[0]:
            raise ValueError("PNG CRC mismatch")
        if cursor == 8:
            if kind != b"IHDR" or count != 13:
                raise ValueError("PNG must start with IHDR")
            size = struct.unpack_from(">II", payload, cursor + 8)
            if not (320 <= size[0] <= 4096 and 480 <= size[1] <= 4096):
                raise ValueError("unexpected simulator image dimensions")
        if kind == b"IDAT":
            found_data = True
        if kind == b"IEND":
            if size and found_data and count == 0 and end + 4 == len(payload):
                return size
            raise ValueError("invalid PNG ending")
        cursor = end + 4
    raise ValueError("no PNG ending")


def curated_images(source, accepted=CAPTURES):
    manifest = source / "manifest.json"
    if not manifest.is_file() or manifest.stat().st_size > 4_000_000:
        raise ValueError("no supported attachment manifest")
    suite = json.loads(manifest.read_text())
    if not isinstance(suite, list):
        raise ValueError("unexpected manifest structure")
    output, rejected = {}, set()
    for test in suite:
        if not isinstance(test, dict):
            continue
        attachments = test.get("attachments")
        if not isinstance(attachments, list):
            continue
        for item in attachments:
            if not isinstance(item, dict) or item.get("isAssociatedWithFailure") is not False:
                continue
            suggested = item.get("suggestedHumanReadableName")
            exported = item.get("exportedFileName")
            if not isinstance(suggested, str) or not isinstance(exported, str):
                continue
            if re.fullmatch(r"[a-zA-Z0-9_.-]{1,180}\.png", exported, flags=re.IGNORECASE) is None:
                continue
            name = next((name for name in accepted if re.fullmatch(
                re.escape(name) + r"(?:_[a-zA-Z0-9_.-]{1,120})?(?:\.png)?",
                suggested, flags=re.IGNORECASE,
            )), None)
            if name is None or name in rejected:
                continue
            if name in output:
                rejected.add(name)
                del output[name]
                continue
            file = source / exported
            if file.is_symlink() or not file.is_file() or file.stat().st_size > LIMIT:
                continue
            data = file.read_bytes()
            try:
                width, height = dimensions(data)
            except ValueError:
                continue
            output[name] = (data, width, height)
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("attachments", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("commit")
    args = parser.parse_args()
    if not re.fullmatch(r"[0-9a-f]{40}", args.commit):
        parser.error("expected exact source commit SHA")
    images = curated_images(args.attachments)
    args.output.mkdir(parents=True, exist_ok=False)
    records = []
    for name, (payload, width, height) in sorted(images.items()):
        filename = name + ".png"
        (args.output / filename).write_bytes(payload)
        records.append(dict(path=filename, sha256=hashlib.sha256(payload).hexdigest(),
                            width=width, height=height))
    index = dict(source_commit=args.commit, target="iOS Simulator", images=records,
                 unavailable=sorted(CAPTURES.difference(images)))
    (args.output / "index.json").write_text(json.dumps(index, indent=2) + "\n")
    print(f"{len(images)} verified images; {len(CAPTURES) - len(images)} missing or rejected")
    # Hashes in the job log, so a reviewer can match a downloaded image to this exact run.
    for record in records:
        print(f"{record['sha256']}  {record['path']}  {record['width']}x{record['height']}")
    return 0 if images else 1


if __name__ == "__main__":
    raise SystemExit(main())
