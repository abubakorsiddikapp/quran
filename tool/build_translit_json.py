#!/usr/bin/env python3
"""tool/translit_src/*.dart (উৎস) থেকে docs/data/translit.json বানায়।
অ্যাপ এই ফাইল প্রথমবার খুলে নামিয়ে নেয় (অ্যাপের সাইজ কমাতে)।
ব্যবহার: python3 tool/build_translit_json.py"""
import re, glob, json

D = 'tool/translit_src/'
j = open(D + 'translit_juz30.dart', encoding='utf8').read()
mo = open(D + 'translit_more.dart', encoding='utf8').read()

def lst(var):
    for f in glob.glob(D + 'translit_*.dart'):
        s = open(f, encoding='utf8').read()
        if f'List<String> {var} =' in s:
            return [l[3:-2] for l in s.split('\n') if l.startswith("  '")]
    raise SystemExit('missing ' + var)

sv = {int(a): b for a, b in re.findall(r"if \(surah == (\d+) && ayahCount >= (k\w+)\.length", j)}
sv[2] = 'kBaqarahTranslit'
full = {}
for src in (mo, j):
    for m in re.finditer(r"^  (\d+): '(.*)',$", src, re.M):
        full[int(m.group(1))] = m.group(2).split('|')

meta = json.load(open('assets/data/surahs.json', encoding='utf8'))
meta = meta if isinstance(meta, list) else next(v for v in meta.values() if isinstance(v, list))
cnt = {}
for m in meta:
    n = m.get('n') or m.get('number')
    cnt[n] = m.get('ayahs') or m.get('ayahCount') or m.get('a')

out = {}
bad = 0
for n in range(1, 115):
    t = lst(sv[n]) if n in sv else full[n]
    if cnt.get(n) and len(t) != cnt[n]:
        print('COUNT MISMATCH', n, len(t), cnt[n]); bad += 1
    out[str(n)] = t
json.dump({'v': 1, 's': out}, open('docs/data/translit.json', 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':'))
print('ok surahs', len(out), 'ayat', sum(len(v) for v in out.values()), 'mismatch', bad)
