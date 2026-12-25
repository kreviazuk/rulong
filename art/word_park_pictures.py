"""Render only mapped PDF regions for the optional local Word Park picture set."""
import argparse
from concurrent.futures import ProcessPoolExecutor
import hashlib
import json
from pathlib import Path

import pymupdf

ROOT = Path(__file__).resolve().parents[1]
SOURCE = "bfa23b1d9c07b44b09ff3d256dc79240903b4ad069acd42846180d135f81e9d3"
PREVIEW_SCALE = 1.15
OUT = ROOT / "assets/word_park"


def partial_page(book, index, areas):
    # Some adjacent labels overlap a rectangular selection. Keep only these
    # portions of the source PDF, in their original positions.
    selection = pymupdf.open()
    page = selection.new_page(width=book[index].rect.width, height=book[index].rect.height)
    for area in areas:
        rect = pymupdf.Rect(area) / PREVIEW_SCALE
        page.show_pdf_page(rect, book, index, clip=rect)
    return page.get_displaylist()


def import_options(name):
    # Request mipmaps for small cards and lossy texture storage on Android.
    path = OUT / (name + ".import")
    if not path.exists():
        path.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n'
                        '[params]\n\ncompress/mode=1\ncompress/lossy_quality=0.8\n'
                        'mipmaps/generate=true\n', encoding="utf-8")


def render_page(job):
    pdf, number, parts = job
    with pymupdf.open(pdf) as book:
        page = book[number + 6].get_displaylist()
        for name, (box, clips) in parts.items():
            scale = min(3.6, 600 / box.width, 500 / box.height)
            source = partial_page(book, number + 6, clips[0]) if clips else page
            pixels = source.get_pixmap(matrix=pymupdf.Matrix(scale, scale), clip=box, alpha=False)
            jpg = pixels.tobytes("jpeg", jpg_quality=87)
            path = OUT / name
            if not path.exists() or path.read_bytes() != jpg:
                path.write_bytes(jpg)
            import_options(name)


def main(pdf, missing_only):
    # The page offset and handwritten rectangles apply to this scan only.
    digest = hashlib.sha256()
    with pdf.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1048576), b""):
            digest.update(chunk)
    if digest.hexdigest() != SOURCE:
        raise SystemExit("PDF 与坐标表使用的版本不一致，已停止。")
    catalog = json.loads((ROOT / "data/word_park.json").read_text(encoding="utf-8"))
    cards = {w[0]: w for area in catalog for level in area["levels"] for w in level["words"]}
    entries = json.loads((ROOT / "data/word_park_pictures.json").read_text(encoding="utf-8"))
    regions = {}
    for key, (english, marker, *details) in entries.items():
        if key not in cards or cards[key][2] != english:
            raise ValueError(f"词库不匹配 {key} {english}")
        if marker in ("art", "number", "symbol"):
            continue
        page, x0, y0, x1, y1, *clips = details
        if not 2 <= page <= 247:
            raise ValueError(f"页码越界 {key}")
        if not (0 <= x0 < x1 <= 704 and 0 <= y0 < y1 <= 911):
            raise ValueError(f"坐标越界 {key}")
        name = f"{page:03d}_{x0}_{y0}_{x1}_{y1}.jpg"
        box = pymupdf.Rect(x0, y0, x1, y1) / PREVIEW_SCALE
        regions.setdefault(page, {})[name] = (box, clips)

    OUT.mkdir(exist_ok=True)
    jobs = []
    for number, parts in regions.items():
        if missing_only:
            parts = {name: part for name, part in parts.items() if not (OUT / name).is_file()}
        if parts:
            jobs.append((pdf, number, parts))
    with ProcessPoolExecutor(max_workers=4) as pool:
        for count, _ in enumerate(pool.map(render_page, jobs), 1):
            if count % 20 == 0:
                print(f"{count}/{len(jobs)}", flush=True)
    print(f"{len(entries)} 个词条，{sum(map(len, regions.values()))} 幅图，{len(regions)} 个来源页")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pdf", type=Path)
    parser.add_argument("--missing-only", action="store_true", help="只提取尚未生成的图")
    args = parser.parse_args()
    main(args.pdf, args.missing_only)
