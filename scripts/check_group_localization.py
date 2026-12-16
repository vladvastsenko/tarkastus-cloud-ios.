import json
import re
from pathlib import Path

word_src = Path("TarkastusCloud/Models/CloudGroupWords.swift").read_text()
language_src = Path("TarkastusCloud/LanguageSelection.swift").read_text()
keys = re.search(r"enum Key: Int, CaseIterable\s*\{\s*case (.*?)\n", word_src).group(1).split(", ")
languages = set(re.search(r"case en, fi, .*?\n", language_src).group(0).strip().removeprefix("case ").split(", "))
data = re.search(r"private static let words: \[String: \[String\]\] = \[(.*?)\n    \]", word_src, re.S).group(1)
rows = json.loads("{" + data + "}")
assert len(keys) == len(set(keys)) and set(rows) == languages and len(rows) == 25
for code, terms in rows.items():
    assert len(terms) == len(keys) and all(phrase.strip() for phrase in terms), code
    if code != "en":
        assert all(phrase != english or (code, key) == ("fr", "grouped") for key, phrase, english in zip(keys, terms, rows["en"])), code
print(f"Report grouping and backup localization: {len(keys)} nonempty entries x {len(rows)} languages")
