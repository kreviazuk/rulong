"""Check the offline Chinese UI, exercise hints and glyphs independently of English."""
import json
from pathlib import Path
import re

from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
HAN = re.compile(r"[\u3400-\u9fff]")
TOKEN = re.compile(r"%(?:[-+0-9.]*[dfs]|%)")


def require(ok, label):
    if not ok:
        raise ValueError(label)


def unique(entries):
    result = {}
    for key, value in entries:
        require(key not in result, f"duplicate localization key: {key!r}")
        result[key] = value
    return result


def read(name):
    return json.loads((DATA / (name + ".json")).read_text("utf-8"), object_pairs_hook=unique)


def main():
    zh = {}
    with TTFont(ROOT / "assets/maple.ttf") as font:
        supported = set(map(chr, font.getBestCmap()))
    for name in ("ui", "base", "lights", "quay", "phrases", "clues", "lookup", "viu_ui", "viu_e", "viu_i"):
        rows = read("zh/" + name)
        require(isinstance(rows, dict) and rows, name)
        for source, value in rows.items():
            require(source.strip() and isinstance(value, str) and HAN.search(value), f"{name} / {source}")
            if name in ("ui", "base", "lights", "quay", "viu_ui"):
                require(TOKEN.findall(source) == TOKEN.findall(value), f"format mismatch: {source}")
        missing = set("".join(rows.values())) - supported - set("\r\n\t")
        require(not missing, f"{name} missing font glyphs: {sorted(missing)}")
        zh[name] = rows
    learner = read("zh/bay33")
    for group in ("STARTERS", "FOLLOW_UP", "FREE"):
        require(learner[group] and all(HAN.search(row[-1]) and not HAN.search(row[-2]) for row in learner[group]), group)
    local = json.dumps(learner, ensure_ascii=False)
    for path in (ROOT/"scripts/features").glob("bay3[345]/**/*"):
        if path.suffix in (".gd",".tres"):
            local += path.read_text("utf-8")
    local += "".join(chr(int(n,16)) for n in re.findall(r"\\u([0-9a-fA-F]{4})",local))
    missing = set(HAN.findall(local)) - supported
    require(not missing, f"bay33/bay34/bay35 missing font glyphs: {sorted(missing)}")
    require(zh["ui"].get("Switch to Chinese") == "中文", "language button")
    require(zh["lookup"].keys() == read("lookup").keys(), "dictionary mismatch")
    ids = {row[0] for area in read("word_park") for level in area["levels"] for row in level["words"]}
    require(zh["clues"].keys() == ids, "word park IDs")
    with TTFont(ROOT / "assets/viu_ipa.ttf") as ipa:
        phonetics = set(map(chr, ipa.getBestCmap()))
    for course, count in (("viu_e", 60), ("viu_i", 100)):
        units = read(course)
        require(len(units) == count, course)
        keys = {f"unit{n+1}" for n in range(count)}
        for i, unit in enumerate(units):
            clues = set()
            for level in unit["levels"]:
                for key, page, en, clue, pronunciation, pos, box in level["words"]:
                    require(key not in keys and page == 8+2*i, key)
                    require(zh[course][key] not in clues, f"duplicate clue: {key}")
                    require(pronunciation and set(pronunciation) <= phonetics, f"IPA: {key}")
                    require(set(en+clue+pos+unit["title"]) <= supported, f"English: {key}")
                    clues.add(zh[course][key])
                    keys.add(key)
        require(zh[course].keys() == keys, f"{course} IDs")
    for decks, columns in ((read("dialogues"), (0, 3)), (read("expressions").values(), (0, 2))):
        missing = {row[i] for deck in decks for row in deck for i in columns} - zh["phrases"].keys()
        require(not missing, f"{len(missing)} missing exercise hints")
    print("Chinese catalog checks passed:", ", ".join(f"{k} {len(v)}" for k, v in zh.items()))


if __name__ == "__main__":
    main()
