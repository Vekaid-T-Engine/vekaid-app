"""Verify today's real publication from the same feeds consumed by VEKAID."""
import json
import sys
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo


def main(paths):
    now = datetime.now(ZoneInfo("Europe/Paris"))
    for name in paths:
        try:
            data = json.loads(Path(name).read_text(encoding="utf-8"))
            stamp = datetime.fromisoformat(data["generatedAt"].replace("Z", "+00:00"))
            if (
                data["version"] == 1
                and stamp.tzinfo is not None
                and stamp <= now
                and stamp.astimezone(now.tzinfo).date() == now.date()
                and isinstance(data["items"], list)
                and data["items"]
            ):
                print("Daily briefing publication date verified:", stamp, "from", name)
                return 0
        except (OSError, ValueError, TypeError, KeyError, AttributeError):
            continue
    print("No valid edition published today (Europe/Paris). Previous editions remain dated.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
