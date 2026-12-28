"""Rebuild Word Park's two Vocabulary in Use courses from local 2017 PDFs.

Run python3 tools/viu_import.py [directory-with-PDFs]. PyMuPDF is required.
The compact catalogs and the optional, private page archives are independent.
"""
import argparse
import json
from pathlib import Path
import re
from zipfile import ZipFile, ZipInfo
from zlib import crc32

import fitz
from viu_index import extract_index

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'data'
# The PDF's ninth page has the printed number 8. The zero-based document
# offset therefore equals the number we display (including in the answer key).
BOOKS = {'e': (60, 176), 'i': (100, 265)}
# These two verb units have only three and four entries in the printed index.
# Complete the shortest rounds with expressions from the corresponding lesson.
EXTRA = {
    44: [('bring somebody something', 'brɪŋ ˈsʌmbədi ˈsʌmθɪŋ'),
         ('bring it back tomorrow', 'brɪŋ ɪt bæk təˈmɒrəʊ')],
    45: [('get home', 'get həʊm'), ('get there', 'get ðeə'), ('get a job', 'get ə dʒɒb')],
}


# Some references still point to units from an older edition. Only redirect
# entries found in the new unit's actual text, illustrations or exercises.
MOVES = [
    ('e', 6, 5, ['How heavy are you?', 'How much do you weigh?', 'How old is he?', 'How tall is …?']),
    ('e', 12, 13, ['telephone (phone)']),
    ('e', 17, 18, ['local']),
    ('e', 25, 27, ['Morocco']),
    ('e', 36, 35, ['watch TV online']),
    ('i', 3, 42, ['cup [sport]']),
    ('i', 20, 19, ['check [examine]']),
    ('i', 22, 23, ['atmosphere']),
    ('i', 24, 25, ['bitter', 'flavour']),
    ('i', 25, 26, ['car park', 'clean', 'dangerous']),
    ('i', 26, 27, ['away [distance]']),
    ('i', 27, 26, ['at night']),
    ('i', 29, 30, ['parcel']),
    ('i', 30, 28, ['motorbike']),
    ('i', 30, 29, ['injure']),
    ('i', 31, 29, ['junction', 'on the way']),
    ('i', 34, 33, ['experiment']),
    ('i', 36, 34, ['psychologist', 'psychology']),
    ('i', 37, 35, ['gun', 'mechanic']),
    ('i', 39, 37, ['out of work']),
    ('i', 41, 39, ['expert']),
    ('i', 42, 41, ['for fun']),
    ('i', 42, 43, ['century']),
    ('i', 43, 44, ['single [record]', 'track [music]']),
    ('i', 44, 45, ['popular', 'tradition']),
    ('i', 47, 45, ['celebrate']),
    ('i', 47, 48, ['available', 'rare [meat]']),
    ('i', 51, 50, ['plenty', 'souvenir']),
    ('i', 55, 54, ['webcam']),
    ('i', 59, 60, ['a long time ago']),
    ('i', 60, 62, ['depth']),
    ('i', 62, 63, ['metal']),
    ('i', 64, 65, ['cancel']),
    ('i', 67, 68, ['can’t stand']),
    ('i', 68, 69, ['cheek']),
    ('i', 70, 71, ['director (of a company)', 'ill']),
    ('i', 71, 72, ['colourful', 'helpful']),
    ('i', 76, 75, ['up and down']),
]


def page_archive(doc, code, end):
    # Extracting the embedded image alone loses all labels, body text and IPA.
    target = ROOT / 'assets' / f'viu_{code}.zip'
    pending = target.with_suffix('.zip.tmp')
    with ZipFile(pending, 'w') as archive:
        for page in range(8, end):
            pix = doc[page].get_pixmap(matrix=fitz.Matrix(1.5, 1.5), alpha=False)
            archive.writestr(ZipInfo(f'{page}.jpg'), pix.tobytes('jpg', jpg_quality=88))
    with ZipFile(pending) as check:
        assert check.testzip() is None and len(check.namelist()) == end - 8
    pending.replace(target)
    print(target.name, end - 8, 'pages,', target.stat().st_size, 'bytes')


def answers(doc, start, stop, count):
    # Keys are continuous across pages. Keep entire page boundaries plus
    # the exact heading offset so a continuation never opens the next unit.
    heads = []
    for number in range(start, stop):
        for block in doc[number].get_text('dict', flags=0)['blocks']:
            for line in block['lines']:
                for span in line['spans']:
                    m = re.fullmatch(r'Unit\s*(\d+)', span['text'].strip())
                    if m and 'Bold' in span['font']:
                        heads.append((number, round(span['bbox'][1])-3, int(m[1])))
    heads.sort()
    assert [h[2] for h in heads] == list(range(1, count+1))
    heads.append((stop, 0, count+1))
    ranges = {}
    for (first, y, unit), (last, bottom, _) in zip(heads, heads[1:]):
        pieces = []
        for page in range(first, min(stop, last+1)):
            lo = y if page == first else 24
            hi = bottom if page == last else 978
            if hi-lo > 36:
                pieces.append([page, lo, hi])
        assert pieces and pieces[0][0] == first
        ranges[unit] = pieces
    return ranges


def lesson_lines(page):
    # Retain glyph coordinates, even on lines without spaces between PDF
    # text spans. A bold headword gets priority over an incidental mention.
    lines = []
    for block in page.get_text('rawdict', flags=0)['blocks']:
        for line in block['lines']:
            if line['bbox'][1] < 65 or line['bbox'][1] > 966:
                continue
            glyphs = []
            for span in line['spans']:
                bold = 'Bold' in span['font']
                for char in span['chars']:
                    c = char['c'].lower().replace("'", '’')
                    glyphs.append((c, char['bbox'], bold))
            lines.append((''.join(g[0] for g in glyphs), glyphs))
    return lines


# In these units the same headword occurs in different senses. Anchor to
# the relevant example and its inflected form, not to the first occurrence.
# The optional number restricts the candidate line by its position in points.
ANCHORS = {
    (2, 'tip [money]'): ('tip', 934),
    (21, 'suit:v'): ('suit', 773),
    (31, 'use:n'): ('use', 936, 566),
    (31, 'use:v'): ('use', 936, 434),
    (37, 'own:v'): ('owned', 864),
    (40, 'increase:n'): ('increase', 312),
    (40, 'decrease:n'): ('decrease', 328),
    (68, 'interest:v'): ('interest', 497),
    (68, 'interests'): ('interests', 546),
    (69, 'cheers [a toast]'): ('cheers', 623),
    (79, 'go away [go on holiday]'): ('go away', 603),
    (79, 'go away [leave]'): ('go away', 587),
    (79, 'go off [electricity]'): ('goes off',),
    (79, 'go off [go bad]'): ('gone off',),
    (79, 'go off [ring]'): ('alarm clock went off',),
    (79, 'go off [explode]'): ('bomb went off',),
    (81, 'make [cause sb to do sth]'): ('makes', 380),
    (81, 'make [force sb to do sth]'): ('made', 429),
    (81, 'take [accept sth]'): ('take', 803),
    (81, 'take [remove sth]'): ('took', 765),
    (81, 'take [steal]'): ('taken', 784),
    (81, 'take [write down]'): ('took', 838),
    (81, 'take (size 12)'): ('take', 873),
    (82, 'miss [avoid]'): ('miss', 936),
    (82, 'miss [not hear]'): ('miss', 854),
    (83, 'get [answer]'): ('get', 344),
    (83, 'get [arrive]'): ('get', 244),
    (83, 'get [become]'): ('gets', 277),
    (83, 'get [do a task]'): ('get', 540),
    (83, 'get [fetch]'): ('get', 311),
    (83, 'get in [enter]'): ('get in', 816),
    (83, 'get in [arrive]'): ('get in', 832),
    (84, 'go [disappear]'): ('gone', 387),
    (84, 'go [lead somewhere]'): ('goes', 348),
    (84, 'go (swimming/shopping, etc.)'): ('go shopping', 138),
    (84, 'go for [choose]'): ('going for', 929),
    (84, 'go for (a swim/drive, etc.)'): ('go (out) for', 154),
    (86, 'experience [sth that happens to you]'): ('experience', 732),
    (86, 'chance [opportunity]'): ('chance', 804),
    (86, 'chance [possibility that sth will happen]'): ('chance', 771),
    (89, 'amazing [very surprising]'): ('amazed', 852),
}


def locate(lines, en, y=None, x=None):
    text = en.split('[')[0].strip().lower().replace("'", '’').rstrip(' …?!.')
    variants = [text, re.sub(r'\(([^()]*)\)', r'\1', text), re.sub(r'\([^()]*\)', '', text)]
    best = None
    if text == "telephone (phone)":
        variants.append("phone")
    if text == "only child":
        variants.append("an only child")
    if text == "on the way":
        variants.append("on my way")
    for option in dict.fromkeys(variants):
        if not option.strip():
            continue
        pattern = re.compile(r'\s*'.join(map(re.escape, option.split())))
        for line, glyphs in lines:
            if not glyphs or (y is not None and abs(glyphs[0][1][1]-y) > 5):
                continue
            if x is not None and abs(glyphs[0][1][0]-x) > 5:
                continue
            for m in pattern.finditer(line):
                i, j = m.span()
                # A change of font weight is often the only word boundary.
                if i and line[i-1].isalpha() and glyphs[i-1][2] == glyphs[i][2]:
                    continue
                if (glyphs[i][2] and len(option) >= 4 and line[j:j+1] == 's'
                        and (j+1 == len(line) or not line[j+1].isalpha())):
                    j += 1
                if j < len(line) and line[j].isalpha() and glyphs[j][2] == glyphs[j-1][2]:
                    continue
                # Some PDF ligatures end in a zero-width character.
                rect = fitz.Rect()
                for _, bounds, _ in glyphs[i:j]:
                    rect |= fitz.Rect(bounds)
                if rect.is_empty:
                    continue
                rank = (not glyphs[i][2], rect.y0, rect.x0)
                if best is None or rank < best[0]:
                    best = rank, [round(v) for v in rect]
        if best:
            return best[1]
    return []


def card_id(code, unit, en, pos):
    # Changes to sort order, level size, hints or translations keep the ID.
    ref = crc32((en+'|'+pos).encode('utf-8'))
    return f'viu-{code}-{unit:03d}-{ref:08x}'


def build_catalog(doc, code, toc, count, end):
    index = extract_index(doc)
    units = {n: [] for n in range(1, count+1)}
    for entry in index:
        for n in entry['units']:
            units[n].append(entry)
    for book, before, after, words in MOVES:
        if book != code:
            continue
        for en in words:
            entry, = (item for item in units[before] if item['en'] == en)
            units[before].remove(entry)
            units[after].append(entry)
    if code == 'e':
        for n, items in EXTRA.items():
            units[n].extend(dict(en=en, ipa=ipa, pos='') for en, ipa in items)
    keys = answers(doc, toc['Answer key'], end, count)
    titles = {int(t.split(' ', 1)[0]): (t.split(' ', 1)[1], p)
              for t, p in toc.items() if re.match(r'^\d+ ', t)}
    ids = set()
    areas = []
    hits = 0
    for n, entries in units.items():
        title, page = titles[n]
        assert page == 6+2*n and len(entries) >= 5
        lines = lesson_lines(doc[page])
        exercise = lesson_lines(doc[page+1])
        cards = []
        for item in entries:
            en, ipa, pos = (item[k] for k in ('en', 'ipa', 'pos'))
            uid = card_id(code, n, en, pos)
            assert uid not in ids, (uid, en)
            ids.add(uid)
            key = (n, en + (':'+pos if pos else ''))
            target = ANCHORS.get(key, (en,)) if code == 'i' else (en,)
            box = locate(lines, *target)
            if not box:
                box = locate(exercise, *target)
                if box:
                    box.append(1)  # Exercise page, not the left-hand page.
            if code == 'i' and key in ANCHORS and not box:
                raise ValueError(f'Could not locate sense: {key}')
            hits += bool(box)
            masked = re.sub('[A-Za-z]+', lambda m: ''.join(
                '_' if i % 2 else ch for i, ch in enumerate(m[0])), en)
            clue = f'U{n} · {masked}' + (f' ({pos})' if pos else '')
            cards.append([uid, page, en, clue, ipa, pos, box])
        # Read in lesson order. Items which could not be located precisely
        # still link to the complete unit, with no guessed highlight.
        cards.sort(key=lambda w: (len(w[6]), w[6][1], w[6][0]) if w[6] else (6, 0, 0))
        groups = (len(cards)+9)//10
        levels = []
        for k in range(groups):
            part = cards[k*len(cards)//groups:(k+1)*len(cards)//groups]
            assert 5 <= len(part) <= 10
            levels.append(dict(title=title, words=part))
        areas.append(dict(title=title, icon='book', answers=keys[n], levels=levels))
    print(code, len(index), 'index entries,', len(ids), 'cards,', hits,
          'located,', sum(len(a['levels']) for a in areas), 'levels')
    return areas


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', nargs='?', type=Path, default=Path.home()/'Downloads')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--pages-only', action='store_true')
    mode.add_argument('--catalog-only', action='store_true')
    args = parser.parse_args()
    paths = {}
    for path in args.folder.glob('*.pdf'):
        if 'vocabulary in use' not in path.stem.lower():
            continue
        with fitz.open(path) as doc:
            for code, (_, expected) in BOOKS.items():
                if len(doc) == expected:
                    if code in paths:
                        raise ValueError(f'Multiple copies of {code} in {args.folder}')
                    paths[code] = path
    if paths.keys() != BOOKS.keys():
        raise ValueError('Expected both Vocabulary in Use PDFs (176 and 265 pages)')
    for code, path in paths.items():
        with fitz.open(path) as doc:
            count = BOOKS[code][0]
            toc = {t: p-1 for _, t, p in doc.get_toc()}
            assert toc['Answer key'] == 8+2*count
            end = toc['Phonemic symbols']
            if not args.pages_only:
                areas = build_catalog(doc, code, toc, count, end)
                text = ',\n'.join(json.dumps(a, ensure_ascii=False, separators=(',', ':')) for a in areas)
                (DATA/f'viu_{code}.json').write_text('[\n'+text+'\n]\n', encoding='utf-8')
            if not args.catalog_only:
                page_archive(doc, code, end)


if __name__ == '__main__':
    main()
