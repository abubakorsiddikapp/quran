import json,collections,sys
def load(p):
    return json.load(open(p,encoding='utf8'))
a=load('alq.json')['data']
by=collections.defaultdict(lambda: collections.defaultdict(list))
for e in a:
    by[e['language']][e['type']+'/'+e['format']].append(e['identifier'])
print('=== AL-QURAN CLOUD: total',len(a),'editions, languages',len(by))
for lang in sorted(by):
    parts=[f"{k}:{len(v)}" for k,v in sorted(by[lang].items())]
    print(lang,' '.join(parts))
print('\n=== TRANSLITERATION editions (alquran.cloud)')
for e in a:
    if e['type']=='transliteration': print(e['identifier'],e['language'],e['englishName'])
print('\n=== TAFSIR editions (alquran.cloud)')
for e in a:
    if e['type']=='tafsir': print(e['identifier'],e['language'],e['englishName'])
try:
    f=load('faw.json')
    print('\n=== FAWAZAHMED0 quran-api: editions',len(f))
    L=collections.defaultdict(list)
    for k,v in f.items(): L[v.get('language')].append(k)
    print('languages',len(L))
    for lang in sorted(L,key=str): print(lang,len(L[lang]),' '.join(L[lang][:6]))
    print('\nlatin/roman editions:')
    for k,v in f.items():
        if 'lad' in k.lower() and ('translit' in k.lower() or v.get('author','').lower().find('translit')>=0): print(k,v.get('language'),v.get('author'))
except Exception as ex: print('faw err',ex)
try:
    h=load('had.json')
    print('\n=== FAWAZAHMED0 hadith-api: collections',len(h))
    for k,v in h.items():
        print(k,v.get('name'),[x['language'] for x in v['collection']][:40])
except Exception as ex: print('had err',ex)
