#!/usr/bin/env python3
"""Immagini leggere per la pagina dei telefoni e per la schermata di caricamento: mappa a metà risoluzione."""
import sys, os
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
out = sys.argv[1]
m = Image.open(R + '/assets/boards/mappa.webp').convert('RGB')
m.resize((2200, 850), Image.LANCZOS).save(out + '/img/mappa.webp', quality=80)
m.resize((1600, 618), Image.LANCZOS).save(out + '/mappa_sfondo.webp', quality=60)
