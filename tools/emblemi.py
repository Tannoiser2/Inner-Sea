#!/usr/bin/env python3
"""Ritaglia dal tabellone ad alta risoluzione gli emblemi rotondi delle dieci civiltà (assets/civs/emblema_<civ>.png)."""
import cv2, numpy as np, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
m = cv2.copyMakeBorder(cv2.imread(R + '/assets/boards/mappa_hd.webp'), 200, 200, 200, 200, cv2.BORDER_REPLICATE)
POS = {'gallia': (1035, 55), 'roma': (1740, 260), 'troia': (3135, 65), 'micene': (2720, 450), 'minosse': (3105, 710),
       'fenicia': (4055, 370), 'egitto': (3990, 1230), 'cartagine': (1655, 1115), 'mauretania': (715, 1445), 'celtiberia': (345, 745)}
for c, (x, y) in POS.items():
    X, Y = x * 2 + 200, y * 2 + 200
    zona = m[Y - 120:Y + 120, X - 120:X + 120]
    g = cv2.medianBlur(cv2.cvtColor(zona, cv2.COLOR_BGR2GRAY), 5)
    cerchi = cv2.HoughCircles(g, cv2.HOUGH_GRADIENT, 1.2, 80, param1=90, param2=30, minRadius=50, maxRadius=80)
    if cerchi is not None:
        cx, cy, r = cerchi[0][0]
        cerchi_ord = sorted(cerchi[0], key=lambda t: (t[0] - 120) ** 2 + (t[1] - 120) ** 2)
        cx, cy, r = cerchi_ord[0]
    else:
        cx, cy, r = 120, 120, 66
    cx, cy, r = int(cx), int(cy), int(r) + 3
    ritaglio = zona[cy - r:cy + r, cx - r:cx + r].copy()
    s = ritaglio.shape[0]
    alfa = np.zeros((s, s), np.uint8)
    cv2.circle(alfa, (s // 2, s // 2), r - 1, 255, -1, cv2.LINE_AA)
    out = np.dstack([ritaglio, alfa])
    out = cv2.resize(out, (160, 160), interpolation=cv2.INTER_AREA)
    cv2.imwrite(f'{R}/assets/civs/emblema_{c}.png', out)
    print(c, cx, cy, r)
