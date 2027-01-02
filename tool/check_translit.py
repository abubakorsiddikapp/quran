#!/usr/bin/env python3
"""উচ্চারণ বনাম আরবি: প্রতিটি আয়াতের ব্যঞ্জনবর্ণ-কাঠামো মিলিয়ে সন্দেহজনক আয়াত খোঁজে।
ব্যবহার: python3 tool/check_translit.py quran.json [সর্বনিম্ন-স্কোর]"""
import re, glob, json, sys, unicodedata, difflib, collections

data = json.load(open(sys.argv[1], encoding='utf8'))
TH = float(sys.argv[2]) if len(sys.argv) > 2 else 0.62

# ---------- উচ্চারণ লোড ----------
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
T = {}
for n in range(1, 115):
    T[n] = lst(sv[n]) if n in sv else full[n]

# ---------- আরবি সাধারণীকরণ ----------
AR = {'ب':'b','ت':'t','ث':'s','ج':'j','ح':'h','خ':'x','د':'d','ذ':'z','ر':'r','ز':'z','س':'s','ش':'S','ص':'s','ض':'d','ط':'t','ظ':'z','ع':"'",'غ':'g','ف':'f','ق':'k','ك':'k','ل':'l','م':'m','ن':'n','ه':'h','ة':'t'}
def ar_norm(t):
    t = unicodedata.normalize('NFKD', t)
    t = ''.join(c for c in t if not unicodedata.combining(c) and c != 'ـ')
    return t
def ar_skel(t):
    t = ar_norm(t)
    out = ''.join(AR.get(c, '') for c in t)
    return re.sub(r'(.)\1+', r'\1', out)

BN = {'ক':'k','খ':'x','গ':'g','ঘ':'g','চ':'j','ছ':'s','জ':'j','ঝ':'z','ট':'t','ঠ':'t','ড':'d','ঢ':'d','ত':'t','থ':'s','দ':'d','ধ':'z','ন':'n','প':'f','ফ':'f','ব':'b','ভ':'b','ম':'m','য':'z','র':'r','ল':'l','শ':'S','ষ':'S','স':'s','হ':'h','‘':"'",'ড়':'r','ঢ়':'r'}
def bn_skel(t):
    t = t.replace('য়্য', '').replace('য়', '')
    t = re.sub(r'[ক-হ]্ব', lambda m: m.group(0)[0], t)   # ক্ব ত্ব দ্ব → মূল বর্ণ
    t = t.replace('ক্ব', 'ক')
    out = ''.join(BN.get(c, '') for c in t)
    return re.sub(r'(.)\1+', r'\1', out)

BIS = re.compile(r'^بسم\s*الله\s*الرحمن\s*الرحيم\s*')
rows = []
persurah = {}
for sd in data['data']['surahs']:
    n = sd['number']
    ays = sd['ayahs']
    if len(ays) != len(T[n]):
        print('COUNT MISMATCH', n, len(ays), len(T[n]))
        continue
    sc = []
    for i, a in enumerate(ays):
        txt = a['text']
        if i == 0 and n not in (1, 9):
            t2 = BIS.sub('', ar_norm(txt).replace('\u0671', 'ا'))
            if t2 != ar_norm(txt).replace('\u0671', 'ا'): txt = t2
        a_s = ar_skel(txt)
        b_s = bn_skel(T[n][i])
        r = difflib.SequenceMatcher(None, a_s, b_s, autojunk=False).ratio() if (a_s or b_s) else 1
        lr = (len(b_s) + 1) / (len(a_s) + 1)
        rows.append((r, lr, n, i + 1, txt, T[n][i]))
        sc.append(r)
    persurah[n] = sum(sc) / len(sc)

print('AYAH COUNT', len(rows))
bad = [x for x in rows if x[0] < TH or x[1] < 0.6 or x[1] > 1.6]
print('FLAGGED', len(bad), 'of', len(rows), 'threshold', TH)
print('--- per-surah mean (lowest 25) ---')
for n, v in sorted(persurah.items(), key=lambda x: x[1])[:25]:
    print(n, round(v, 3))
print('--- flagged ayat (lowest first) ---')
for r, lr, n, a, ar, tr in sorted(bad)[:int(sys.argv[3]) if len(sys.argv) > 3 else 400]:
    print(f'## {n}:{a} score={r:.2f} len={lr:.2f}\nAR: {ar}\nBN: {tr}')
