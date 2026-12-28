"""Extract the three-column index of the 2017 Vocabulary in Use PDFs offline."""
from collections import Counter
import re

import fitz

# Printed and PDF page numbers differ by one. Resolve via the PDF bookmarks.
# The first page of each index includes explanatory text above its first row.
_FORMATS = {
    60: ("Irregular verbs", 130, 1506, 1785),
    100: ("Acknowledgements", 160, 2660, 2970),
}
_REF = re.compile(r"(\??)\s*(\d+(?:,\s*\d+)*,?)")
_POS = re.compile(r" (adj, n|n, v|adj|n|v)(?=$| \[)")


# These entries lack a transcription in the index. Mark the supplied readings
# separately so the source and our own study aids can be distinguished.
_ADDED = {
    "come to stay": "kʌm tə steɪ",
    "can’t afford (it)": "kɑːnt əˈfɔːd (ɪt)",
    "dresses (well)": "ˈdresɪz (wel)",
    "proud (of)": "praʊd (əv)",
    "reasonable (amount)": "ˈriːzənəbəl (əˈmaʊnt)",
    "shining": "ˈʃaɪnɪŋ",
    "twenty-euro note": "ˌtwenti ˈjʊərəʊ nəʊt",
    "twentyish": "ˈtwentiɪʃ",
}

# Broken syllables, stray characters and stress marks in the printed index.
_IPA_FIXES = {
    "ˌdɒkjəˈmentə ri": "ˌdɒkjəˈmentəri",
    "əʊ ’ klɒk": "əˈklɒk",
    "ˈɔːdə ˈnʌm. bə": "ˈɔːdə ˈnʌmbə",
    "ˈkrwæs. ã": "ˈkrwæs.ã",
    "bleɪm sʌmbɒdy fɔː ˈsʌmθɪŋ": "bleɪm ˈsʌmbɒdi fɔː ˈsʌmθɪŋ",
    "haʊ lɒŋ / waɪd x ɪz": "haʊ lɒŋ / waɪd ɪz",
    "səˈʤest x": "səˈʤest",
    "ˈdiːˈkriːs": "ˈdiːkriːs",
    "diːkriːs": "dɪˈkriːs",
    "aɪm ˈlʌkɪŋ fɔː": "aɪm ˈlʊkɪŋ fɔː",
}


def _spans(doc, first, stop, top):
    for number in range(first, stop):
        blocks = doc[number].get_text(
            "dict", flags=fitz.TEXTFLAGS_DICT & ~fitz.TEXT_PRESERVE_IMAGES
        )["blocks"]
        spans = [
            span
            for block in blocks
            for line in block["lines"]
            for span in line["spans"]
            if (number != first or span["origin"][1] >= top)
            and span["origin"][1] < 980
        ]
        # The columns shift on some pages. Each left margin appears much more
        # often than the indented continuation lines or the variable-width IPA.
        margins = sorted(x for x, _ in Counter(
            round(s["origin"][0]) for s in spans
        ).most_common(3))
        if len(margins) != 3 or min(b-a for a, b in zip(margins, margins[1:])) < 180:
            raise ValueError(f"Unexpected index columns on PDF page {number + 1}")

        def order(span):
            x, y = span["origin"]
            return sum(x >= margin - 2 for margin in margins), y, x

        yield from sorted(spans, key=order)


def _entry(head, pronunciation, units, limit):
    en = " ".join(" ".join(head).split()).replace("- ing )", "-ing)")
    en = en.replace("sportsprogramme", "sports programme").replace("[ ", "[")
    en = en.replace("'", "’").replace("(’ s)", "(’s)")
    en = re.sub(r" *\.{3,}", " …", en)
    pos = _POS.search(en)
    ipa = " ".join(" ".join(pronunciation).split()).replace(" ?", "?")
    if not en or not units or not all(1 <= n <= limit for n in units):
        raise ValueError(f"Invalid index entry {en!r}, units {units}")
    # The Intermediate index prints 60, but the hyperlink and the phrase
    # itself both point to unit 95, Formal and informal English.
    if en == "a load of rubbish" and units == [60]:
        units = [95]
    item = {
        "en": _POS.sub("", en),
        "ipa": _IPA_FIXES.get(ipa, ipa).replace("ʤ", "dʒ"),
        "units": units,
        "pos": pos.group(1) if pos else "",
    }
    if not ipa and en in _ADDED:
        item.update(ipa=_ADDED[en], ipa_added=True)
    return item


def extract_index(doc: fitz.Document) -> list:
    """Return index headwords, British transcriptions, all unit refs and POS."""
    toc = {name: page - 1 for _, name, page in doc.get_toc()}
    limit = sum(bool(re.match(r"^\d+ ", title)) for title in toc)
    if limit not in _FORMATS:
        raise ValueError("Expected the Elementary or Pre-Intermediate 2017 edition")
    end, top, expected, refs = _FORMATS[limit]
    items = []
    head, pronunciation, units = [], [], []
    # A record ends at its unit references, not at a line or column break.
    # Both the pronunciation and the list of references can wrap separately.
    for span in _spans(doc, toc["Index"], toc[end], top):
        part = span["text"].strip()
        # Elementary's "town hall" unit number appears twice without a gap.
        if head == ["town hall"] and part == "2929":
            part = "29"
        ref = _REF.fullmatch(part)
        if ref:
            if ref.group(1):
                pronunciation.append("?")
            units.extend(int(n) for n in re.findall(r"\d+", ref.group(2)))
        elif span["color"] or part == "/":
            pronunciation.append(part)
        else:
            if units:
                items.append(_entry(head, pronunciation, units, limit))
                head, pronunciation, units = [], [], []
            head.append(part)
    items.append(_entry(head, pronunciation, units, limit))
    if len(items) != expected:
        raise ValueError(f"Expected {expected} index rows, found {len(items)}")
    # Intermediate prints "student loan" twice in unit 19, once without IPA.
    items = [i for i in items if i["en"] != "student loan" or i["ipa"]]
    counts = Counter(n for i in items for n in i["units"])
    if len(counts) != limit or sum(counts.values()) != refs:
        raise ValueError("Unexpected index unit coverage")
    if not all(i["ipa"] for i in items):
        raise ValueError("Missing index transcription")
    return items
