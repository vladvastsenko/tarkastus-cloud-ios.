"""Validate translation drafts without treating them as shipped locales."""
from pathlib import Path
import argparse
import json
import re

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "TarkastusCloud"
ACTIVE = set("en fi sv nb da et lv lt ru de fr es it pl nl pt cs sk hu ro bg hr sl el uk".split())
ADDITIONAL = set("fr es it de pl nl pt cs sk hu ro bg hr sl el uk".split())
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--require-complete", action="store_true")
args = parser.parse_args()
errors = []
base = {}
for key, value in re.findall(r'^\s*("(?:\\.|[^"\\])*")\s*=\s*("(?:\\.|[^"\\])*");\s*$', (APP / "en.lproj/Localizable.strings").read_text(encoding="utf-8"), re.M):
    base[json.loads(key)] = json.loads(value)
pdf = {key: json.loads(values)[1] for key, values in re.findall(r'^\s*"([^"]+)": (\[.*\]),?$', (APP / "PDF/PDFTranslation.swift").read_text(encoding="utf-8"), re.M)}
formats = lambda text: sorted(re.findall(r'%(?:\d+\$)?(?:lld|ld|d|@|f|s)', text))
seen = set()
missing = 0
for path in sorted((ROOT / "localization/staged").glob("android-cloud-*.json")):
    data = json.loads(path.read_text(encoding="utf-8"))
    for locale, draft in sorted(data["locales"].items()):
        if locale in seen or locale not in ADDITIONAL:
            errors.append(f"{path}: unexpected or repeated locale {locale}")
        seen.add(locale)
        for group, expected, missing_key in (("ui", base, "missingUI"), ("pdf", pdf, "missingPDF")):
            supplied = draft[group]
            absent = set(expected) - supplied.keys()
            declared = draft[missing_key]
            if len(set(declared)) != len(declared) or set(declared) != absent:
                errors.append(f"{locale}/{group}: missing-key inventory is stale")
            for key, value in supplied.items():
                if key not in expected or not isinstance(value, str) or not value.strip():
                    errors.append(f"{locale}/{group}: invalid key or empty value: {key}")
                elif formats(value) != formats(expected[key]):
                    errors.append(f"{locale}/{group}: format mismatch: {key}")
            missing += len(absent)
            if args.require_complete and absent:
                errors.append(f"{locale}/{group}: {len(absent)} keys still missing")
        if locale in ACTIVE:
            if draft["missingUI"] or draft["missingPDF"] or not (APP / f"{locale}.lproj/Localizable.strings").is_file():
                errors.append(f"{locale}: active locale must be complete and packaged")
        elif (APP / f"{locale}.lproj").exists():
            errors.append(f"{locale}: draft language must not be packaged before activation review")
        print(f"{locale}: UI {len(draft['ui'])}/{len(base)}, PDF {len(draft['pdf'])}/{len(pdf)}")
if seen != ADDITIONAL:
    errors.append(f"Staged locale inventory mismatch: {sorted(seen ^ ADDITIONAL)}")
registry = (APP / "LanguageSelection.swift").read_text(encoding="utf-8")
cases = re.search(r'enum AppLanguage[^\{]*\{\s*case\s+([^\n]+)', registry)
if not cases or set(x.strip() for x in cases[1].split(",")) != ACTIVE:
    errors.append("Active picker must match shipped locales")
if errors:
    raise SystemExit("\n".join(errors))
print(f"Staged {len(seen)} locales; {missing} untranslated UI/PDF entries. Dynamic labels and rendering require separate review.")
