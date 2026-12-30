#!/usr/bin/env python3
"""Controlla che ogni carattere usato nei testi del gioco esista nei caratteri (niente quadratini).

Uso: python3 tools/controlla_glifi.py
Legge le stringhe degli script GDScript, i testi tradotti (it/en), carte, mappa, regolamento e pagina dei
telefoni, e le confronta con Cinzel (titoli) ed EB Garamond (testi). Esce con errore se manca qualcosa.
"""
import csv, glob, json, os, re, sys
from fontTools.ttLib import TTFont

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
testi = []
for f in glob.glob(R + '/scripts/**/*.gd', recursive=True):
    src = open(f, encoding='utf-8').read()
    src = '\n'.join(l for l in src.splitlines() if not l.strip().startswith('#'))
    testi += [t.replace('\\n', ' ').replace('\\"', '"') for t in re.findall(r'"((?:[^"\\]|\\.)*)"', src)]
for riga in csv.reader(open(R + '/data/localization/testi.csv', encoding='utf-8')):
    testi += riga[1:]
c = json.load(open(R + '/data/carte.json', encoding='utf-8'))
for x in c['fato'] + c['meraviglie']:
    testi += [x.get('nome', ''), x.get('nome_en', ''), x.get('testo', ''), x.get('testo_en', '')]
for a in json.load(open(R + '/data/mappa.json', encoding='utf-8'))['aree']:
    testi += [a['nome'], a['nome_en']]
for f in glob.glob(R + '/data/regolamento/*.txt'):
    testi.append(re.sub(r'\[/?[a-z]+[^\]]*\]', '', open(f, encoding='utf-8').read()))
for f in [R + '/web/js/telefono.js', R + '/web/shell.html', R + '/web/telefono.html']:
    src = open(f, encoding='utf-8').read()
    src = re.sub(r'(?m)^\s*//[^\n]*', '', src)
    src = re.sub(r'<style>.*?</style>', '', src, flags=re.S)
    testi += re.findall(r"'((?:[^'\\]|\\.)*)'", src)
    testi += re.findall(r'>([^<>{}]+)<', src)
caratteri = set(''.join(testi)) - set('\n\t\r')
errori = 0
for font in ['Cinzel-Bold.ttf', 'Cinzel-Regular.ttf', 'EBGaramond-Medium.ttf', 'EBGaramond-Bold.ttf', 'EBGaramond-Italic.ttf']:
    cmap = TTFont(R + '/assets/fonts/' + font).getBestCmap()
    manca = sorted(ch for ch in caratteri if ord(ch) not in cmap and ord(ch) > 31)
    if manca:
        print(f'{font}: mancano {"".join(manca)!r} ' + ' '.join(f'U+{ord(ch):04X}' for ch in manca))
        errori += 1
    else:
        print(f'{font}: tutti i {len(caratteri)} caratteri presenti')
sys.exit(1 if errori else 0)
