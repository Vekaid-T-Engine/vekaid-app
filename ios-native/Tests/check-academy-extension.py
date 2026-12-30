import json
import plistlib
import sys
from zipfile import ZipFile


def verify(archive, expected):
    root = "Payload/VEKAID.app/"
    widget = root + "PlugIns/AcademyWidget.appex/"
    with ZipFile(archive) as ipa:
        def read(name):
            if ipa.namelist().count(name) != 1:
                raise ValueError("Missing or duplicate " + name)
            return ipa.read(name)

        app = plistlib.loads(read(root + "Info.plist"))
        extension = plistlib.loads(read(widget + "Info.plist"))
        if app["CFBundleVersion"] != expected or extension["CFBundleVersion"] != expected:
            raise ValueError("Unexpected app or widget build")
        if extension["CFBundleIdentifier"] != app["CFBundleIdentifier"] + ".academy":
            raise ValueError("Widget parent mismatch")
        if extension["CFBundleShortVersionString"] != app["CFBundleShortVersionString"]:
            raise ValueError("Marketing versions differ")
        if extension["NSExtension"]["NSExtensionPointIdentifier"] != "com.apple.widgetkit-extension":
            raise ValueError("Invalid WidgetKit extension point")
        if extension["CFBundleExecutable"] != "AcademyWidget" or not read(widget + "AcademyWidget"):
            raise ValueError("Missing widget binary")
        if app.get("NSSupportsLiveActivities") is not True or "audio" not in app.get("UIBackgroundModes", []):
            raise ValueError("Missing Live Activity or audio configuration")
        if not any("vekaid-academy" in row.get("CFBundleURLSchemes", []) for row in app.get("CFBundleURLTypes", [])):
            raise ValueError("Missing Academy URL scheme")
        languages = json.loads(read(widget + "Academy-practice-v1.json"))["languages"]
        def ids(language):
            result = []
            for group in languages[language]:
                for item in group["questions"]:
                    if not all(isinstance(item[key], str) and item[key].strip() for key in ("title", "question", "correct")):
                        raise ValueError("Missing daily question copy")
                    if type(item["id"]) is not int or not 1000 <= item["id"] <= 9999:
                        raise ValueError("Unsupported practice route")
                    result.append(item["id"])
            return result
        fr = ids("fr")
        if not fr or len(set(fr)) != len(fr) or fr != ids("en"):
            raise ValueError("Daily question IDs missing, duplicated or misaligned")


if __name__ == "__main__":
    verify(sys.argv[1], sys.argv[2])
