"""Catch untranslated built-in text before a Maple Bay build."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
HAN = re.compile(r"[\u3040-\u30ff\u3400-\u9fff]")
# Stored child IDs and a chat safety rule are deliberately locale independent.
NON_DISPLAY = {
    "features/lights/kids.gd": "const NAMES=",
    "features/world_context.gd": "return Guard._has(text.to_lower(),",
}


def check(condition, message):
    if not condition:
        raise ValueError(message)


def main():
    scripts = ROOT / "scripts"
    count = 0
    for path in sorted(scripts.rglob("*.gd")):
        name = path.relative_to(scripts).as_posix()
        if name == "features/legacy_english.gd":
            continue
        count += 1
        for n, line in enumerate(path.read_text("utf-8").splitlines(), 1):
            line = line.lstrip()
            if not HAN.search(line) or line.startswith("#"):
                continue
            if name in NON_DISPLAY and line.startswith(NON_DISPLAY[name]):
                continue
            check(not HAN.search(line.partition("#")[0]), f"{name}:{n} untranslated text")

    for pattern in ("*.gd", "*.tscn", "*.svg"):
        for path in (ROOT / "assets").rglob(pattern):
            check(not HAN.search(path.read_text("utf-8")), f"check embedded text in {path.name}")

    catalogs = sorted((ROOT / "data").glob("*.json"))
    for path in catalogs:
        data = json.loads(path.read_text("utf-8"))
        check(not HAN.search(json.dumps(data, ensure_ascii=False)), f"{path.name} needs translation")
        if path.name == "lookup.json":
            check(len(data) >= 18000, "incomplete dictionary")
            check(all(isinstance(v, str) and v.strip() for v in data.values()), "empty definition")
        if path.name == "word_park.json":
            for area in data:
                for level in area["levels"]:
                    for key, _, word, clue in level["words"]:
                        check(word.casefold() != clue.casefold() and " · " in clue, f"{key} needs a clue")
    for name in ("project.godot", "export_presets.cfg", "native/build.gradle", "native/macvoice.plist"):
        check(not HAN.search((ROOT / name).read_text("utf-8")), f"check app labels in {name}")
    print(f"English text checked in {count} scripts, {len(catalogs)} catalogs and app labels.")


if __name__ == "__main__":
    main()
