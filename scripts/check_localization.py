from pathlib import Path
import re, json
root = Path("TarkastusCloud")
langs = "en fi et sv nb da lv lt ru de fr es it pl nl pt cs sk hu ro bg hr sl el uk".split()
errors = []
tables = {}
pattern = re.compile(r'^\s*("(?:\\.|[^"\\])*")\s*=\s*("(?:\\.|[^"\\])*");\s*$')
for lang in langs:
    table = {}
    for n, line in enumerate((root / f"{lang}.lproj/Localizable.strings").read_text().splitlines(), 1):
        if not line.strip() or line.strip().startswith("//"):
            continue
        m = pattern.fullmatch(line)
        if not m:
            errors.append(f"{lang}:{n}: malformed entry")
            continue
        k, v = map(json.loads, m.groups())
        if k in table or not v.strip():
            errors.append(f"{lang}: duplicate or empty key {k}")
        table[k] = v
    tables[lang] = table
base = tables["en"]
formats = lambda s: sorted(re.findall(r'%(?:\d+\$)?(?:lld|ld|d|@|f|s)', s))
for lang, table in tables.items():
    for k in base.keys() ^ table.keys():
        errors.append(f"{lang}: key mismatch {k}")
    for k in base.keys() & table.keys():
        if formats(base[k]) != formats(table[k]):
            errors.append(f"{lang}: format mismatch {k}")
calls = re.compile(r'\b(?:Text|Button|Section|TextField|SecureField|Picker|Toggle|Label|NavigationLink|navigationTitle|alert|confirmationDialog|AppMessage\.text)\("([^"\\]+)"')
for path in root.rglob("*.swift"):
    for k in calls.findall(path.read_text()):
        if k not in base:
            errors.append(f"{path}: missing UI key {k}")
pdf = (root / "PDF/PDFTranslation.swift").read_text()
pdf_keys = set()
for k, values in re.findall(r'^\s*"([^"]+)": (\[.*\]),?$', pdf, re.M):
    values = json.loads(values)
    if k in pdf_keys or len(values) != len(langs) or any(not isinstance(v, str) or not v.strip() for v in values):
        errors.append(f"PDF: invalid translation {k}")
    pdf_keys.add(k)
report = (root / "PDF/ReportPDF.swift").read_text()
for k in re.findall(r'\b(?:tr|field)\("([^"]+)"', report):
    if k not in pdf_keys:
        errors.append(f"PDF: missing key {k}")
if not pdf_keys:
    errors.append("PDF: no translations parsed")
# Dynamic strings used by report editors and app services must cover the same locales.
dynamic_groups = [
    ("Models/CloudCustomReport.swift", r'pick\([^,\n]+,\s*(\[(?:"(?:\\.|[^"\\])*"\s*,?\s*)+\])', 20),
    ("Models/CloudPDFOptions.swift", r'pick\([^,\n]+,\s*(\[(?:"(?:\\.|[^"\\])*"\s*,?\s*)+\])', 10),
    ("Models/CloudPlan.swift", r'pick\([^,\n]+,\s*(\[(?:"(?:\\.|[^"\\])*"\s*,?\s*)+\])', 15),
    ("CloudTemplateTransferView.swift", r'pick\([^,\n]+,\s*(\[(?:"(?:\\.|[^"\\])*"\s*,?\s*)+\])', 2),
    ("Models/GeneralInspectionReport.swift", r'(?:values =|^\s*\.\w+:)\s*(\[(?:"(?:\\.|[^"\\])*"\s*,?\s*)+\])', 16),
]
for filename, regex, minimum in dynamic_groups:
    rows = re.findall(regex, (root / filename).read_text(encoding="utf-8"), re.M)
    if len(rows) < minimum:
        errors.append(f"{filename}: missing dynamic label rows")
    for row in rows:
        values = json.loads(row)
        if len(values) != len(langs) or any(not isinstance(v, str) or not v.strip() for v in values):
            errors.append(f"{filename}: incomplete dynamic label {values[0]}")
for filename, size in [
    ("CloudPremium.swift", 11), ("CloudNetwork.swift", 2),
    ("CloudAds.swift", 1), ("LanguageSelection.swift", 3)
]:
    pairs = re.findall(r'^\s*"([a-z]{2})": (\[.*\]|"(?:\\.|[^"\\])*"),?("\n".join(errors))
print(f"Localization OK: {len(base)} UI keys x {len(langs)} languages; {len(pdf_keys)} PDF keys")
, (root / filename).read_text(encoding="utf-8"), re.M)
    if len(pairs) != len(langs) or {code for code, _ in pairs} != set(langs):
        errors.append(f"{filename}: incomplete dynamic locale set")
    for code, value in pairs:
        values = json.loads(value)
        if isinstance(values, str):
            values = [values]
        if len(values) != size or any(not isinstance(v, str) or not v.strip() for v in values):
            errors.append(f"{filename}: incomplete dynamic strings for {code}")

if errors:
    raise SystemExit("\n".join(errors))
print(f"Localization OK: {len(base)} UI keys x {len(langs)} languages; {len(pdf_keys)} PDF keys")
