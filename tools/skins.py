#!/usr/bin/env python3
"""
TOUGEN ANKI Crimson Inferno - skin swap (client side only).

Changes, in the game tables (gamedata@table), which 3D model is loaded for a character or costume.
The models themselves and the server are not touched: the server still sees your usual character and costume.

  python skins.py list  <tables.assets> <out.txt>                 -> characters and models you can use
  python skins.py apply <in.assets> <out.assets> skins.txt [--size <file whose size to match>]

skins.txt, one line per swap ("#" = comment):
  pc_oni_shiki01 = pc_oni_shiki03                   # Shiki [Rakshasa Academy] looks like Shiki [Enki]
  pc_oni_shiki09 = pc_oni_shiki09_costume02 icons   # also swap the icons (if the target has its own)
"""
import json, os, re, struct, sys, warnings

warnings.filterwarnings("ignore")
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "pylib"))
import UnityPy  # noqa: E402

UnityPy.config.FALLBACK_UNITY_VERSION = "6000.3.22f1"
TABLES = ("character_costume.json", "character_base_battle.json")
ICONS = ("character_big_icon", "character_small_icon", "character_icon", "character_wide_icon")


def char(m):
    """pc_oni_shiki03_costume02 -> shiki"""
    x = re.match(r"pc_[a-z]+_([a-z]+)", m)
    return x.group(1) if x else m


MODELS = json.load(open(os.path.join(HERE, "skins_models.json"), encoding="utf-8"))


def raw(obj):
    s = obj.read().m_Script
    return s if isinstance(s, str) else bytes(s).decode("utf-8-sig")


def load(path):
    env = UnityPy.load(path)
    objs = {p.rsplit("/", 1)[-1]: o for p, o in env.container.items() if "/table/" in p and "/lang/" not in p}
    lang = {}
    for p, o in env.container.items():
        if "/table/lang/jpn/" in p and p.endswith(".json"):   # after the language patch, "jpn" holds your language
            try:
                for i in json.loads(raw(o)).get("stringData", []):
                    lang[i["key"]] = i.get("value")
            except Exception:
                pass
    return env, objs, lang


def rows(objs):
    cost = json.loads(raw(objs["character_costume.json"]))["costume"]
    base = json.loads(raw(objs["character_base_battle.json"]))["character"]
    return cost, base


def read_skins(path):
    out = []
    for n, line in enumerate(open(path, encoding="utf-8-sig"), 1):
        line = line.split("#", 1)[0].strip()
        if not line:
            continue
        m = re.match(r"^([\w]+)\s*=\s*([\w]+)(\s+(?:icons|iconos))?$", line)
        if not m:
            sys.exit(f"skins.txt, line {n}: cannot read it -> {line}")
        out.append((m.group(1), m.group(2), bool(m.group(3))))
    return out


def cmd_apply(src, dst, skins_txt, size_of=None):
    swaps = read_skins(skins_txt)
    env, objs, _ = load(src)
    cost, base = rows(objs)
    used = {r["character_model"] for r in cost} | {r["character_model"] for r in base}
    icons_of = {}
    for r in base + cost:   # costumes win over the base character
        icons_of[r["character_model"]] = {k: r[k] for k in ICONS if r.get(k)}
    if len({o for o, _, _ in swaps}) != len(swaps):
        sys.exit("skins.txt: the same model appears twice on the left.")
    for o, d, _ in swaps:
        if o not in used:
            sys.exit(f"'{o}' is not the model of any character or costume (see skins_list.txt).")
        if d not in MODELS:
            sys.exit(f"'{d}' is not one of the game's models (see skins_list.txt).")
        if char(o) != char(d):
            print(f"WARNING: {o} -> {d} is another character: animations may look odd.")
    swap_map = {o: (d, ic) for o, d, ic in swaps}
    total = 0
    for name in TABLES:
        obj = objs[name]
        text = raw(obj)
        n_name = 0

        def model(m):
            nonlocal n_name
            n_name += 1
            return m.group(1) + swap_map[m.group(2)][0] + m.group(3)
        pat = r'("character_model"\s*:\s*")(' + "|".join(map(re.escape, swap_map)) + r')(")'
        # icons are changed inside the same {...} row as the model
        def row_sub(b):
            mm = re.search(r'"character_model"\s*:\s*"([^"]+)"', b.group(0))
            if not mm or mm.group(1) not in swap_map:
                return b.group(0)
            d, ic = swap_map[mm.group(1)]
            s = re.sub(pat, model, b.group(0))
            if ic:
                src_ic = icons_of.get(d)
                if not src_ic:
                    print(f"WARNING: {d} has no icons of its own; keeping the usual ones.")
                else:
                    for k, v in src_ic.items():
                        s = re.sub(r'("' + k + r'"\s*:\s*")[^"]*(")', lambda x: x.group(1) + v + x.group(2), s)
            return s
        new = re.sub(r"\{[^{}]*\}", row_sub, text)
        if n_name:
            data = obj.read()
            data.m_Script = new
            data.save()
        print(f"{name}: {n_name} rows changed")
        total += n_name
    # Same exact size as the input (zero padding + total size fixed in the header), like the tested language patch.
    target = max(os.path.getsize(src), os.path.getsize(size_of) if size_of else 0)
    out = bytearray(env.file.save(packer=(0x43, 3)))
    if len(out) > target:
        sys.exit(f"ERROR: the result ({len(out)}) is bigger than the original ({target}). Nothing written.")
    pos = out.index(b"\0", out.index(b"\0", 12) + 1) + 1
    out += b"\0" * (target - len(out))
    out[pos:pos + 8] = struct.pack(">q", target)
    with open(dst + ".tmp", "wb") as fh:
        fh.write(out)
    os.replace(dst + ".tmp", dst)
    print(f"Done: {len(swaps)} skins, {total} rows. Written {dst}")


def cmd_list(src, out):
    _, objs, L = load(src)
    cost, base = rows(objs)
    tr = lambda k: (L.get(k) or "").strip()
    lines = ["TOUGEN ANKI models for skins.txt  (left = what you have, right = what you want to see)", ""]
    by_char = {}
    for r in base:
        label = f"{tr(r['character_prefix_title'])} {tr(r['character_fullname'])}".strip()
        key = char(r["character_model"])
        by_char.setdefault(key, []).append(("CHARACTER", r["character_model"], label))
    for r in cost:
        if r["default_grant"]:
            continue
        key = char(r["character_model"])
        label = tr(r["costume_name"]) or r["costume_name"]
        if label.startswith("shop_costume_name") or "번역" in label or re.search(r"[가-힣]", label):
            label = "(costume without a name yet)"
        note = "" if r["character_model"] in MODELS else "  [not in your files yet]"
        by_char.setdefault(key, []).append(("costume", r["character_model"], label + note))
    known = {m for v in by_char.values() for _, m, _ in v}
    for m in MODELS:
        if m not in known:
            by_char.setdefault(char(m), []).append(("story", m, "(story or unreleased version)"))
    for key in sorted(by_char):
        lines.append(f"== {key.capitalize()} ==")
        for kind, m, n in sorted(by_char[key], key=lambda x: (("CHARACTER", "costume", "story").index(x[0]), x[1])):
            lines.append(f"  {m:32} {kind:10} {n}")
        lines.append("")
    open(out, "w", encoding="utf-8-sig").write("\r\n".join(lines))
    print("Written", out)


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) == 3 and a[0] == "list":
        cmd_list(a[1], a[2])
    elif len(a) in (4, 6) and a[0] == "apply" and (len(a) == 4 or a[4] == "--size"):
        cmd_apply(a[1], a[2], a[3], a[5] if len(a) == 6 else None)
    else:
        sys.exit(__doc__)
