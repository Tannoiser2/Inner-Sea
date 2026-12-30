#!/usr/bin/env python3
"""Estrae gli asset del modulo TTS ufficiale (cartella Mods scompattata dal .ttsmod)
e li salva nel progetto Godot in formato webp, con nomi stabili indipendenti dalla lingua.
Uso: python3 tools/estrai_asset.py <cartella Mods> <cartella progetto>"""
import sys, os, glob
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
mods, prog = sys.argv[1], sys.argv[2]
img = lambda frag: Image.open(glob.glob(os.path.join(mods, 'Images', '*' + frag + '*'))[0])
out = lambda *p: os.path.join(prog, 'assets', *p)

def taglia_foglio(frag, n, primo_id, cartella, ruota=None):
    sh = img(frag).convert('RGB'); cw, ch = sh.width // 10, sh.height // 6
    for i in range(n):
        c = sh.crop(((i % 10) * cw, (i // 10) * ch, (i % 10 + 1) * cw, (i // 10 + 1) * ch))
        if ruota: c = c.rotate(ruota, expand=True)
        c.save(out('cards', cartella, f'{primo_id + i:03d}.webp'), quality=88)
# Fato 1-55 (foglio 4) e 56-103 (foglio 3); Meraviglie 1-7 (foglio 1, ruotate in orizzontale)
taglia_foglio('FBBCB6512CA0', 55, 1, 'fate')
taglia_foglio('A9508A5EE5A8', 48, 56, 'fate')
taglia_foglio('5D5A9FDCD51C', 7, 1, 'wonder', ruota=-90)  # 1 Giardini, 2 Tempio, 3 Biblioteca, 4 Faro, 5 Piramide, 6 Mausoleo, 7 Scala
img('C2936C6EFA7B').convert('RGB').save(out('cards', 'dorso_fato.webp'), quality=88)
img('0EF9BB975464').convert('RGB').rotate(-90, expand=True).save(out('cards', 'dorso_meraviglia.webp'), quality=88)
# Tabellone: versione da tavolo (4400 px) e versione dettagliata per lo zoom (8800 px)
m = img('3BB6BA075BD4').convert('RGB')
m.resize((4400, 1700), Image.LANCZOS).save(out('boards', 'mappa.webp'), quality=86)
m.save(os.path.join(prog, 'sorgenti', 'mappa_hd.webp'), quality=82)
civ = ['cartagine', 'celtiberia', 'egitto', 'gallia', 'mauretania', 'minosse', 'micene', 'fenicia', 'roma', 'troia']
fr = ['28AF0708CA', '595EEB16B5', '98C57858F8', '20A42B2280', '5625F51872', '506F7E4BB0', '445B5CA2CF', '550B01862A', '1202C49128', '0365799091']
for c, f in zip(civ, fr):
    img(f).convert('RGB').save(out('civs', c + '.webp'), quality=88)
blocchi = ['grande_biblioteca', 'grandi_giardini', 'grande_faro', 'grande_tempio', 'scala_divina', 'grande_piramide', 'mausoleo']
for b, f in zip(blocchi, ['BE014AD29FF7', '67E9EE971AF7', '318EF2C24A35', 'F8CE2C4F5A1B', '8CB74972199A', '932789C4B9ED', '03969DFE9A74']):
    img(f).convert('RGB').save(out('tokens', 'blocco_' + b + '.webp'), quality=90)
print('fatto')
