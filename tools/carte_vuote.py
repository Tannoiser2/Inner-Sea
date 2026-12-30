#!/usr/bin/env python3
"""Prepara le carte «vuote»: toglie dal titolo e dal riquadro del testo le scritte inglesi (inpainting),
così il gioco può scriverci sopra il testo italiano con i suoi caratteri. Lascia illustrazioni, cornici,
simboli N/C/I e numero della carta. Uso: python3 tools/carte_vuote.py"""
import cv2, numpy as np, os, glob
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')

def ripulisci(img, box, soglia=26, protezioni=(), modo='scuro', allarga=4, k=41):
    """Toglie le scritte da un riquadro: le zone di testo diventano lo sfondo della carta stessa (sfocato)."""
    x0, y0, x1, y1 = box
    zona = img[y0:y1, x0:x1].copy()
    g = cv2.cvtColor(zona, cv2.COLOR_BGR2GRAY).astype(np.int16)
    fondo_g = cv2.medianBlur(cv2.cvtColor(zona, cv2.COLOR_BGR2GRAY), k).astype(np.int16)
    if modo == 'scuro':
        diff = fondo_g - g
    elif modo == 'chiaro':
        diff = g - fondo_g
    else:
        diff = np.abs(g - fondo_g)
    mask = (diff > soglia).astype(np.uint8) * 255
    b, gg, r = zona[..., 0].astype(int), zona[..., 1].astype(int), zona[..., 2].astype(int)
    rosso = (r > 150) & (gg < 110) & (b < 110)
    mask[rosso] = 0
    for (a, bb, c, d) in protezioni:
        mask[max(0, bb - y0):max(0, d - y0), max(0, a - x0):max(0, c - x0)] = 0
    mask = cv2.dilate(mask, np.ones((3, 3), np.uint8), iterations=allarga)
    # sfondo: la carta senza le scritte (inpainting) poi molto sfocata, per non lasciare aloni
    base = cv2.inpaint(zona, mask, 9, cv2.INPAINT_TELEA)
    liscio = cv2.medianBlur(base, k | 1)
    liscio = cv2.GaussianBlur(liscio, (0, 0), 3)
    m = cv2.GaussianBlur(mask.astype(np.float32) / 255.0, (0, 0), 3)[..., None]
    m = np.clip(m * 1.6, 0, 1)
    for (a, bb, c, d) in protezioni:
        m[max(0, bb - y0):max(0, d - y0), max(0, a - x0):max(0, c - x0)] = 0
    zona = (zona * (1 - m) + liscio * m).astype(np.uint8)
    img[y0:y1, x0:x1] = zona

def riempi(img, box, k=61):
    """Riempie tutto il riquadro con il suo sfondo molto sfocato (per i pannelli lisci)."""
    x0, y0, x1, y1 = box
    zona = img[y0:y1, x0:x1]
    liscio = cv2.GaussianBlur(cv2.medianBlur(zona, k | 1), (0, 0), 6)
    img[y0:y1, x0:x1] = liscio

def inizio_testo(img):
    """Inizio del riquadro di pergamena: la prima riga di testo inglese (letta con l'OCR), poi su per lo
    spazio vuoto fino al bordo dell'illustrazione."""
    import pytesseract
    from pytesseract import Output
    h, w = img.shape[:2]
    d = pytesseract.image_to_data(cv2.cvtColor(img, cv2.COLOR_BGR2RGB), output_type=Output.DICT)
    tops = [d['top'][k] for k in range(len(d['text'])) if len(d['text'][k].strip()) >= 2 and float(d['conf'][k]) > 70 and d['top'][k] > h * 0.42]
    if not tops:
        return int(h * 0.572)
    g = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY).astype(np.int16)
    fondo = cv2.medianBlur(cv2.cvtColor(img, cv2.COLOR_BGR2GRAY), 31).astype(np.int16)
    dens = ((fondo - g) > 45)[:, 60:w - 60].mean(axis=1)
    y = min(tops) - 6
    while y > int(h * 0.45) and dens[y] <= 0.012:
        y -= 1
    return y + 5

TOP = {}

def fato(path, out, evento, inv=False):
    img = cv2.imread(path)
    h, w = img.shape[:2]
    if evento:
        img = cv2.rotate(img, cv2.ROTATE_90_CLOCKWISE)  # in orizzontale: titolo in alto, testo a sinistra
        H, W = img.shape[:2]
        ripulisci(img, (0, 0, W, int(H * 0.165)), 22, [(0, 0, int(W * 0.1), int(H * 0.15))])
        ripulisci(img, (0, int(H * 0.27), int(W * 0.515), H), 26)
        ripulisci(img, (int(W * 0.13), int(H * 0.17), int(W * 0.515), int(H * 0.3)), 26)
    else:
        prot = [(0, 70, 80, int(h * 0.3))]
        if inv:
            prot.append((15, 75, 80, 140))
        ripulisci(img, (0, 0, w, int(h * 0.19)), 22, prot)
        top = max(int(h * 0.48), inizio_testo(img))
        TOP[os.path.basename(path)] = round(top / h, 4)
        ripulisci(img, (0, top, w, h - 4), 26, [(0, h - 74, 64, h)])
    cv2.imwrite(out, img, [cv2.IMWRITE_WEBP_QUALITY, 90])

def pannello(img, box, sfuma=0, seme=1):
    """Pannello liscio con il colore medio del riquadro e una leggera grana: il testo italiano ci va sopra."""
    x0, y0, x1, y1 = box
    zona = img[y0:y1, x0:x1].astype(np.float32)
    colore = np.median(zona.reshape(-1, 3), axis=0)
    rng = np.random.default_rng(seme)
    grana = cv2.GaussianBlur(rng.normal(0, 1, zona.shape[:2]).astype(np.float32), (0, 0), 7)
    grana = grana / (np.abs(grana).max() + 1e-6) * 14 + cv2.GaussianBlur(rng.normal(0, 1, zona.shape[:2]).astype(np.float32), (0, 0), 1.2) * 4
    nuovo = np.clip(colore[None, None, :] + grana[..., None], 0, 255)
    if sfuma > 0:
        alfa = np.ones(zona.shape[:2], np.float32)
        ramp = np.linspace(1, 0, sfuma)
        alfa[:, -sfuma:] = ramp[None, :]
        nuovo = nuovo * alfa[..., None] + zona * (1 - alfa[..., None])
    img[y0:y1, x0:x1] = nuovo.astype(np.uint8)

def meraviglia(path, out, i):
    img = cv2.imread(path)
    h, w = img.shape[:2]
    pannello(img, (0, int(h * 0.175), int(w * 0.685), h), sfuma=30, seme=i)
    pannello(img, (0, 0, int(w * 0.67), int(h * 0.175)), sfuma=18, seme=i + 10)
    cv2.imwrite(out, img, [cv2.IMWRITE_WEBP_QUALITY, 90])

os.makedirs(R + '/assets/cards/vuote', exist_ok=True)
for i in range(1, 104):
    fato(f'{R}/assets/cards/fate/{i:03d}.webp', f'{R}/assets/cards/vuote/f{i:03d}.webp', i == 62 or i >= 98, i in (25, 90, 91))
for i in range(1, 8):
    meraviglia(f'{R}/assets/cards/wonder/{i:03d}.webp', f'{R}/assets/cards/vuote/m{i:03d}.webp', i)
import json
c = json.load(open(R + '/data/carte.json'))
for x in c['fato']:
    k = f"{int(x['id']):03d}.webp"
    if k in TOP:
        x['testo_y'] = TOP[k]
json.dump(c, open(R + '/data/carte.json', 'w'), ensure_ascii=False, indent=1)
print('fatto', sorted(TOP.values())[:8], sorted(TOP.values())[-5:])
