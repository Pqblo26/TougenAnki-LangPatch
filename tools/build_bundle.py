#!/usr/bin/env python3
"""
TOUGEN ANKI Crimson Inferno - language patch builder.

The Japanese client already ships the text tables of 12 languages inside
gamedata@table.standalonewindows64.assets (plain JSON in a Unity bundle).
The client always shows the "jpn" tables, so this script copies the language
you want into the "jpn" slot and writes a new bundle.

Examples:
  python build_bundle.py stats  original.assets
  python build_bundle.py build  original.assets patched.assets --lang es --fallback eng,jpn
  python build_bundle.py dump   original.assets out_dir --lang eng
  python build_bundle.py build  original.assets patched.assets --lang eng --overrides my_translation/

After a game update (maintenance):
  python build_bundle.py todo   original.assets todo --lang es --overrides translations/es --old original.prev.assets
  (fill "translation" in todo/*.json)
  python build_bundle.py merge  todo translations/es
  python build_bundle.py check  original.assets translations/es
"""
import argparse, json, os, re, sys, warnings

warnings.filterwarnings("ignore")  # UnityPy warns about the stripped Unity version

# setup.ps1 installs UnityPy next to the scripts, in ..\pylib
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "pylib"))
try:
    import UnityPy
except ImportError:
    sys.exit("UnityPy is missing. Install it with:  python -m pip install UnityPy")

# The bundles have their Unity version stripped; this is the version in UnityPlayer.dll.
DEFAULT_UNITY = "6000.3.22f1"
LANGS = ["jpn", "kor", "eng", "es", "fr", "de", "it", "pt", "id", "th", "zh_cn", "zh_tw"]
TARGET = "jpn"
PLACEHOLDER = "번역 중"          # Korean "translating": untranslated entry
HANGUL = re.compile(r"[가-힣]")
CJK = re.compile(r"[぀-ヿ一-鿿]")


def load(path, unity_version):
    UnityPy.config.FALLBACK_UNITY_VERSION = unity_version
    warnings.simplefilter("ignore")
    env = UnityPy.load(path)
    tables = {}
    for p, obj in env.container.items():
        if "/table/lang/" in p:
            lang, name = p.split("/table/lang/")[1].split("/")
            tables[(lang, name)] = obj
    if not tables:
        sys.exit("No language tables found: is this gamedata@table.standalonewindows64.assets?")
    return env, tables


def raw(obj):
    s = obj.read().m_Script
    return s.encode("utf-8", "surrogateescape") if isinstance(s, str) else bytes(s)


def parse(obj):
    return json.loads(raw(obj).decode("utf-8-sig"))


def entries(doc):
    """Returns (list_key, list) of a table: most use "stringData"."""
    for k, v in doc.items():
        if isinstance(v, list):
            return k, v
    return None, []


def usable(value, lang):
    if not isinstance(value, str) or not value.strip() or value.strip() == PLACEHOLDER:
        return False
    if lang != "kor" and HANGUL.search(value):
        return False
    return True


def keymap(obj, lang):
    _, items = entries(parse(obj))
    return {i["key"]: i.get("value") for i in items if isinstance(i, dict) and "key" in i and usable(i.get("value"), lang)}


def load_overrides(folder):
    """overrides/<table>.json, table = file name (e.g. string_common.json). Each entry can be
    {"key": "text"} or the format written by `dump`: {"key": {"jpn": ..., "<lang>": ..., "translation": "text"}}.
    Empty translations are ignored."""
    out = {}
    if folder:
        for f in os.listdir(folder):
            if f.endswith(".json"):
                with open(os.path.join(folder, f), encoding="utf-8-sig") as fh:
                    data = json.load(fh)
                out[f] = {k: (v.get("translation") if isinstance(v, dict) else v) for k, v in data.items()}
    return out


def cmd_stats(a):
    _, tables = load(a.src, a.unity_version)
    names = sorted({n for (_, n) in tables})
    print(f"{'lang':6} {'translated':>10} {'total':>7}  %")
    for lang in LANGS:
        ok = tot = 0
        for n in names:
            if (lang, n) not in tables:
                continue
            _, items = entries(parse(tables[(lang, n)]))
            for i in items:
                if not isinstance(i, dict) or "key" not in i:
                    continue
                tot += 1
                v = i.get("value")
                if usable(v, lang) and (lang in ("jpn", "zh_cn", "zh_tw") or not CJK.search(v or "")):
                    ok += 1
        if tot:
            print(f"{lang:6} {ok:10} {tot:7}  {100*ok/tot:4.0f}%")


def cmd_dump(a):
    _, tables = load(a.src, a.unity_version)
    os.makedirs(a.out, exist_ok=True)
    jpn = {n: obj for (l, n), obj in tables.items() if l == TARGET}
    for (lang, name), obj in tables.items():
        if lang != a.lang:
            continue
        _, items = entries(parse(obj))
        if not items:
            continue
        ja = keymap(jpn[name], TARGET) if name in jpn else {}
        # {"key": {"jpn": "...", "<lang>": "..."}} so you can translate side by side
        rows = {i["key"]: {"jpn": ja.get(i["key"]), a.lang: i.get("value"), "translation": ""}
                for i in items if isinstance(i, dict) and "key" in i}
        with open(os.path.join(a.out, name), "w", encoding="utf-8") as fh:
            json.dump(rows, fh, ensure_ascii=False, indent=1)
    print("Dumped to", a.out)


def cmd_build(a):
    env, tables = load(a.src, a.unity_version)
    chain = [a.lang] + [l for l in a.fallback.split(",") if l and l != a.lang]
    for l in chain:
        if l not in LANGS:
            sys.exit(f"Unknown language '{l}'. Use one of: {', '.join(LANGS)}")
    overrides = load_overrides(a.overrides)

    # Safety: refuse to build from a bundle that is already patched
    probe = "string_common.json"
    if a.lang != TARGET and (TARGET, probe) in tables and (a.lang, probe) in tables:
        ja, xx = keymap(tables[(TARGET, probe)], TARGET), keymap(tables[(a.lang, probe)], a.lang)
        same = sum(1 for k, v in xx.items() if ja.get(k) == v and re.search(r"[A-Za-z]{4}", v))
        if same > 0.5 * max(len(xx), 1):
            sys.exit("This bundle already looks patched. Use the ORIGINAL file (see README).")

    stats = {l: 0 for l in chain}; stats["overrides"] = 0; total = 0
    for (lang, name), obj in list(tables.items()):
        if lang != TARGET:
            continue
        doc = parse(obj)
        listkey, items = entries(doc)
        if not items:
            continue
        maps = [(l, keymap(tables[(l, name)], l) if (l, name) in tables else {}) for l in chain]
        ov = overrides.get(name, {})
        for item in items:
            if not isinstance(item, dict) or "key" not in item:
                continue
            total += 1
            k = item["key"]
            if isinstance(ov.get(k), str) and ov[k].strip():
                item["value"] = ov[k]; stats["overrides"] += 1; continue
            for l, m in maps:
                if k in m:
                    item["value"] = m[k]; stats[l] += 1; break
        data = obj.read()
        data.m_Script = json.dumps(doc, ensure_ascii=False, indent="\t").replace("\n", "\r\n")
        data.save()

    with open(a.out, "wb") as fh:
        # LZ4HC like the original bundles
        fh.write(env.file.save(packer=(0x43, 3)))
    print(f"{total} texts: " + ", ".join(f"{k}={v}" for k, v in stats.items()))
    print("Written:", a.out)


# Tags, placeholders and line breaks that a translation must keep: {0}, <color=...>, %s, \\n
TOKEN = re.compile(r"\{[^}]*\}|<[\x21-\x7e][^>　-鿿]*>|%[sd]")
KANA = re.compile(r"[ぁ-んァ-ン]")


def write_json(path, data):
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(data, fh, ensure_ascii=False, indent=1)


def skipped(name, skip):
    return any(s and s in name for s in skip)


def cmd_todo(a):
    """Texts that still fall back (no official text in --lang and no override), and, with --old,
    overrides whose Japanese text changed in the update. One JSON per table, same format as `dump`."""
    _, tables = load(a.src, a.unity_version)
    old = load(a.old, a.unity_version)[1] if a.old else None
    overrides = load_overrides(a.overrides)
    skip = [s.strip() for s in (a.skip or "").split(",")]
    os.makedirs(a.out, exist_ok=True)
    for f in os.listdir(a.out):   # start clean: old to-do files would be merged twice
        if f.endswith(".json"):
            os.remove(os.path.join(a.out, f))
    counts = {"new": 0, "missing": 0, "changed": 0}
    for (lang, name), obj in sorted(tables.items()):
        if lang != TARGET or skipped(name, skip):
            continue
        ja = keymap(obj, TARGET)
        off = keymap(tables[(a.lang, name)], a.lang) if (a.lang, name) in tables else {}
        ref = keymap(tables[("eng", name)], "eng") if a.lang != "eng" and ("eng", name) in tables else {}
        oja = keymap(old[(TARGET, name)], TARGET) if old and (TARGET, name) in old else None
        ov = overrides.get(name, {})
        rows = {}
        for k, j in ja.items():
            mine = ov.get(k) if isinstance(ov.get(k), str) and ov[k].strip() else None
            if mine:
                if oja is not None and k in oja and oja[k] != j:
                    rows[k] = {"status": "changed", "jpn_before": oja[k], "jpn": j, "eng": ref.get(k), "translation": mine}
                    counts["changed"] += 1
                continue
            if k in off:
                continue
            status = "new" if oja is not None and k not in oja else "missing"
            rows[k] = {"status": status, "jpn": j, "eng": ref.get(k), "translation": ""}
            counts[status] += 1
        if rows:
            write_json(os.path.join(a.out, name), rows)
    print(f"To translate: {counts['new']} new, {counts['missing']} missing from before; "
          f"{counts['changed']} of yours to review (Japanese changed). Files in {a.out}")


def cmd_merge(a):
    """Copies the filled "translation" fields of a to-do (or dump) folder into an overrides folder."""
    os.makedirs(a.overrides, exist_ok=True)
    added = changed = 0
    for f in sorted(os.listdir(a.todo)):
        if not f.endswith(".json"):
            continue
        with open(os.path.join(a.todo, f), encoding="utf-8-sig") as fh:
            todo = json.load(fh)
        path = os.path.join(a.overrides, f)
        cur = {}
        if os.path.exists(path):
            with open(path, encoding="utf-8-sig") as fh:
                cur = json.load(fh)
        n0 = len(cur); edits = 0
        for k, v in todo.items():
            t = v.get("translation") if isinstance(v, dict) else v
            if isinstance(t, str) and t.strip() and cur.get(k) != t:
                edits += k in cur
                cur[k] = t
        if len(cur) != n0 or edits:
            write_json(path, cur)
            added += len(cur) - n0; changed += edits
    print(f"Merged into {a.overrides}: {added} new, {changed} updated.")


def cmd_check(a):
    """Checks an overrides folder against the Japanese text: same tags/placeholders, no Japanese left."""
    _, tables = load(a.src, a.unity_version)
    overrides = load_overrides(a.overrides)
    bad = total = 0
    for name, ov in sorted(overrides.items()):
        ja = keymap(tables[(TARGET, name)], TARGET) if (TARGET, name) in tables else {}
        for k, t in ov.items():
            if not isinstance(t, str) or not t.strip():
                continue
            total += 1
            if k not in ja:
                continue   # key gone from the game: harmless
            src = ja[k]
            problem = None
            if sorted(TOKEN.findall(src)) != sorted(TOKEN.findall(t)):
                problem = "tags/placeholders differ"
            elif KANA.search(t):
                problem = "Japanese left in the translation"
            if problem:
                bad += 1
                print(f"{name} {k}: {problem}\n   jpn: {src!r}\n   you: {t!r}")
    print(f"{total} translations checked, {bad} problems.")
    sys.exit(1 if bad else 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--unity-version", default=DEFAULT_UNITY)
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("stats", help="show how much of each language is translated"); s.add_argument("src")
    d = sub.add_parser("dump", help="export one language to JSON files, next to the Japanese"); d.add_argument("src"); d.add_argument("out"); d.add_argument("--lang", required=True)
    b = sub.add_parser("build", help="write a patched bundle")
    b.add_argument("src"); b.add_argument("out")
    b.add_argument("--lang", required=True, help="language to show: " + ", ".join(LANGS))
    b.add_argument("--fallback", default="eng,jpn", help="languages used, in order, where --lang has no text")
    b.add_argument("--overrides", help="folder with <table>.json files {key: text} (your own translations)")
    t = sub.add_parser("todo", help="export what is still untranslated (and, with --old, what changed in an update)")
    t.add_argument("src"); t.add_argument("out")
    t.add_argument("--lang", required=True)
    t.add_argument("--overrides", help="your translations folder")
    t.add_argument("--old", help="the previous original bundle, to find new and changed texts")
    t.add_argument("--skip", help="comma list of table name parts to leave out (e.g. messenger,scenario)")
    m = sub.add_parser("merge", help="copy the filled translations of a todo/dump folder into an overrides folder")
    m.add_argument("todo"); m.add_argument("overrides")
    c = sub.add_parser("check", help="check an overrides folder against the Japanese (tags, placeholders)")
    c.add_argument("src"); c.add_argument("overrides")
    a = ap.parse_args()
    {"stats": cmd_stats, "dump": cmd_dump, "build": cmd_build,
     "todo": cmd_todo, "merge": cmd_merge, "check": cmd_check}[a.cmd](a)


if __name__ == "__main__":
    main()
