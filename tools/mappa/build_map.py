import numpy as np, json, cv2, re
from PIL import Image
from scipy import ndimage as ndi
exec(open('seeds.py').read())
lab=np.load('lab.npy'); names=json.load(open('names.json')); d=json.load(open('adj.json'))
H,W=lab.shape
IT={'Tarraconensis':'Tarraconense','Aquitania':'Aquitania','Idubeda':'Idubeda','Tarraco':'Tarraco','Edetani':'Edetani','Celt-Iberia':'Celtiberia',
'Saguntum':'Sagunto','Baetica':'Betica','Gades':'Gades','Novo Carthago':'Carthago Nova','Tingitana':'Tingitana','Atlas':'Atlante','Mauretania':'Mauretania',
'Numidia':'Numidia','Saldae':'Saldae','Carthage':'Cartagine','Thapsus':'Tapso','Tripolitania':'Tripolitania','Leptis':'Leptis','Sirt':'Sirte',
'Cyrenaica':'Cirenaica','Marmarica':'Marmarica','Libya':'Libia','Nile Delta':'Delta del Nilo','Egypt':'Egitto','Sinai':'Sinai','Petra':'Petra','Kush':'Kush',
'Canaan':'Canaan','Tyre':'Tiro','Palmyra':'Palmira','Phoenicia':'Fenicia','Hamath':'Hamath','Al Mina':'Al Mina','Carchemish':'Karkemish','Tarsus':'Tarso',
'Phrygia':'Frigia','Cilicia':'Cilicia','Lydia':'Lidia','Troy':'Troia','Ionia':'Ionia','Salamis':'Salamina','Citium':'Cizio','Minos':'Minosse',
'Kydonia':'Cidonia','Mycenae':'Micene','Laconia':'Laconia','Thessaly':'Tessaglia','Illyria':'Illiria','Macedon':'Macedonia','Dalmatia':'Dalmazia',
'Noricum':'Norico','Tarentum':'Taranto','Brutium':'Bruzio','Samnium':'Sannio','Apulia':'Apulia','Rome':'Roma','Umbria':'Umbria','Etruria':'Etruria',
'Liguria':'Liguria','Massilia':'Massalia','Gaul':'Gallia','Corsica':'Corsica','Sardinia':'Sardegna','Nora':'Nora','Baleares':'Baleari','Sicily':'Sicilia',
'Syracuse':'Siracusa','Melite':'Melite','Atlantic':'Atlantico','Pillars of Hercules':"Colonne d'Ercole",'Iberian Sea':'Mare Iberico',
'Numidian Sea':'Mare Numidico','Balearic Sea':'Mare delle Baleari','Gulf of Tarraco':'Golfo di Tarraco','Western Mediterranean':'Mediterraneo Occidentale',
'Sea of Sardinia':'Mare di Sardegna','Ligurian Sea':'Mar Ligure','Bay of Capua':'Baia di Capua','Tyrrhenian Sea':'Mar Tirreno','Gulf of Naples':'Golfo di Napoli',
'Saldic Sea':'Mare Saldico','Carthaginian Sea':'Mare Cartaginese','Sea of Sicily':'Mare di Sicilia','African Sea':'Mare Africano','Gulf of Leptis':'Golfo di Leptis',
'Bay of Sirt':'Baia della Sirte','Gulf of Sidra':'Golfo di Sidra','Central Mediterranean':'Mediterraneo Centrale','Eastern Mediterranean':'Mediterraneo Orientale',
'Libyan Sea':'Mare Libico','Egyptian Sea':'Mare Egizio','Red Sea':'Mar Rosso','Gulf of Sidon':'Golfo di Sidone','Levantine Sea':'Mar di Levante',
'Strait of Al Mina':'Stretto di Al Mina','Cilician Strait':'Stretto di Cilicia','Minoan Sea':'Mare Minoico','Myrtoan Sea':'Mar Mirtoo','Aegean Sea':'Mar Egeo',
'Icarian Sea':'Mare Icario','Trojan Sea':'Mare Troiano','Thracian Sea':'Mare di Tracia','Ionian Sea':'Mar Ionio','Gulf of Taranto':'Golfo di Taranto',
'Adriatic Sea':'Mar Adriatico','Gulf of Dalmatia':'Golfo di Dalmazia','Upper Adriatic':'Alto Adriatico'}
HOME={'Rome':'roma','Carthage':'cartagine','Celt-Iberia':'celtiberia','Gaul':'gallia','Mauretania':'mauretania','Mycenae':'micene','Troy':'troia',
'Phoenicia':'fenicia','Minos':'minosse','Egypt':'egitto'}
ISOLE={'corsica':['Corsica'],'sardegna':['Sardinia','Nora'],'baleari':['Baleares'],'sicilia':['Sicily','Syracuse'],'melite':['Melite'],
'cipro':['Salamis','Citium'],'creta':['Minos','Kydonia']}
ISOLE_MARI={'corsica':['Ligurian Sea','Sea of Sardinia','Bay of Capua'],
'sardegna':['Sea of Sardinia','Bay of Capua','Tyrrhenian Sea','Carthaginian Sea','Saldic Sea'],
'baleari':['Balearic Sea','Gulf of Tarraco','Sea of Sardinia','Western Mediterranean','Numidian Sea'],
'sicilia':['Tyrrhenian Sea','Gulf of Naples','Sea of Sicily','Carthaginian Sea'],
'melite':['Carthaginian Sea','Sea of Sicily','African Sea','Gulf of Leptis'],
'cipro':['Cilician Strait','Strait of Al Mina','Levantine Sea','Eastern Mediterranean'],
'creta':['Myrtoan Sea','Minoan Sea','Eastern Mediterranean']}
MARI_MARI=[('Pillars of Hercules','Iberian Sea'),('Iberian Sea','Numidian Sea'),('Numidian Sea','Balearic Sea'),('Numidian Sea','Western Mediterranean'),
('Balearic Sea','Gulf of Tarraco'),('Gulf of Tarraco','Sea of Sardinia'),('Gulf of Tarraco','Ligurian Sea'),('Ligurian Sea','Sea of Sardinia'),
('Ligurian Sea','Bay of Capua'),('Sea of Sardinia','Bay of Capua'),('Sea of Sardinia','Western Mediterranean'),('Sea of Sardinia','Saldic Sea'),
('Western Mediterranean','Saldic Sea'),('Saldic Sea','Carthaginian Sea'),('Bay of Capua','Tyrrhenian Sea'),('Tyrrhenian Sea','Carthaginian Sea'),
('Tyrrhenian Sea','Gulf of Naples'),('Gulf of Naples','Sea of Sicily'),('Carthaginian Sea','Sea of Sicily'),('Carthaginian Sea','African Sea'),
('African Sea','Gulf of Leptis'),('Sea of Sicily','Gulf of Leptis'),('Sea of Sicily','Gulf of Taranto'),('Sea of Sicily','Central Mediterranean'),
('Gulf of Leptis','Central Mediterranean'),('Gulf of Leptis','Bay of Sirt'),('Bay of Sirt','Central Mediterranean'),('Bay of Sirt','Gulf of Sidra'),
('Gulf of Sidra','Central Mediterranean'),('Gulf of Sidra','Eastern Mediterranean'),('Gulf of Sidra','Libyan Sea'),
('Central Mediterranean','Eastern Mediterranean'),('Central Mediterranean','Gulf of Taranto'),('Central Mediterranean','Ionian Sea'),
('Central Mediterranean','Myrtoan Sea'),('Eastern Mediterranean','Libyan Sea'),('Eastern Mediterranean','Egyptian Sea'),
('Eastern Mediterranean','Gulf of Sidon'),('Eastern Mediterranean','Levantine Sea'),('Eastern Mediterranean','Minoan Sea'),
('Eastern Mediterranean','Myrtoan Sea'),('Libyan Sea','Egyptian Sea'),('Egyptian Sea','Gulf of Sidon'),('Gulf of Sidon','Levantine Sea'),
('Levantine Sea','Strait of Al Mina'),('Strait of Al Mina','Cilician Strait'),('Cilician Strait','Minoan Sea'),('Minoan Sea','Myrtoan Sea'),
('Minoan Sea','Icarian Sea'),('Icarian Sea','Aegean Sea'),('Icarian Sea','Trojan Sea'),('Trojan Sea','Thracian Sea'),('Trojan Sea','Aegean Sea'),
('Thracian Sea','Aegean Sea'),('Aegean Sea','Myrtoan Sea'),('Myrtoan Sea','Ionian Sea'),('Ionian Sea','Gulf of Taranto'),('Ionian Sea','Adriatic Sea'),
('Gulf of Taranto','Adriatic Sea'),('Adriatic Sea','Gulf of Dalmatia'),('Gulf of Dalmatia','Upper Adriatic')]
# coste fissate a mano (sovrascrivono il calcolo per questi mari)
COSTE={'Upper Adriatic':['Umbria','Apulia'],'Gulf of Dalmatia':['Noricum','Dalmatia'],'Adriatic Sea':['Apulia','Tarentum','Illyria','Dalmatia'],
'Cilician Strait':['Cilicia','Tarsus'],'Central Mediterranean':[],'Eastern Mediterranean':[],'Minoan Sea':['Lydia'],
'Gulf of Taranto':['Tarentum','Brutium'],'Ionian Sea':['Illyria','Mycenae','Laconia'],'Myrtoan Sea':['Laconia','Mycenae'],
'Gulf of Sidra':['Cyrenaica','Marmarica'],'Egyptian Sea':['Libya','Nile Delta','Sinai'],'Gulf of Sidon':['Sinai','Tyre'],
'Levantine Sea':['Phoenicia','Al Mina'],'Sea of Sicily':['Carthage','Brutium'],'Carthaginian Sea':['Carthage'],'Saldic Sea':['Saldae','Carthage'],
'Tyrrhenian Sea':['Rome'],'Bay of Capua':['Rome','Etruria'],'Gulf of Naples':['Samnium','Tarentum','Brutium'],'Numidian Sea':['Novo Carthago','Numidia','Mauretania'],
'Balearic Sea':['Edetani','Saguntum'],'Western Mediterranean':['Numidia','Saldae'],'Sea of Sardinia':[],'Ligurian Sea':['Massilia','Liguria','Etruria'],
'Gulf of Tarraco':['Tarraco','Edetani','Massilia']}
TOGLI_TERRA=[('Saguntum','Idubeda'),('Sinai','Canaan')]
AGGIUNGI_TERRA=[('Rome','Samnium')]
kind={n:A[n][0] for n in names}
adj={n:set() for n in names}
def link(a,b):
    adj[a].add(b); adj[b].add(a)
# terra-terra dal calcolo
for a in names:
    if kind[a]!='land': continue
    for b,c in d['adj'][a].items():
        if kind[b]=='land' and c>1500 and not any(set((a,b))==set(p) for p in TOGLI_TERRA):
            if not any(a in g and b in g for g in ISOLE.values()) and (any(a in g for g in ISOLE.values()) or any(b in g for g in ISOLE.values())): continue
            link(a,b)
for a,b in AGGIUNGI_TERRA: link(a,b)
for g in ISOLE.values():
    for i in range(len(g)):
        for j in range(i+1,len(g)): link(g[i],g[j])
# terra-mare
for s in names:
    if kind[s]=='land': continue
    if s in COSTE:
        for l in COSTE[s]: link(s,l)
    else:
        for b,c in d['adj'][s].items():
            if kind[b]=='land' and c>3000 and not any(b in g for g in ISOLE.values()): link(s,b)
for g,seas in ISOLE_MARI.items():
    for l in ISOLE[g]:
        for s in seas: link(l,s)
for a,b in MARI_MARI: link(a,b)
# pulizia: nessun mare profondo tocca terra
for s in ('Central Mediterranean','Eastern Mediterranean'):
    for b in list(adj[s]):
        if kind[b]=='land' and not any(b in g for g in (ISOLE['cipro'],ISOLE['creta'])): adj[s].discard(b); adj[b].discard(s)
EDGE={k:set(v) for k,v in d['edge'].items()}
EDGE['Tarraconensis']={'W'}
slug=lambda n: re.sub(r'[^a-z]+','_',n.lower()).strip('_')
out=[]
DT_all=None
for i,n in enumerate(names):
    k=i+1; mask=(lab==k)
    dt=ndi.distance_transform_edt(np.pad(mask,1))[1:-1,1:-1]
    y,x=np.unravel_index(np.argmax(dt),dt.shape)
    e=EDGE.get(n,set())
    out.append({'id':slug(n),'nome_en':n,'nome':IT[n],'tipo':{'land':'terra','sea':'mare','deep':'profondo'}[kind[n]],
      'casa':HOME.get(n,''),'isola':next((g for g,v in ISOLE.items() if n in v),''),
      'centro':[int(x),int(y)],'raggio':int(dt.max()),
      'bordi':sorted(set(('S' if x=='S*' else x) for x in e)),
      'adiacenti':sorted(slug(b) for b in adj[n]),'colore':k})
ids={o['id']:o for o in out}
for o in out:
    for b in o['adiacenti']: assert o['id'] in ids[b]['adiacenti']
json.dump({'larghezza':W,'altezza':H,'aree':out},open('/home/claude/inner-sea/data/mappa.json','w'),ensure_ascii=False,indent=1)
# mappa degli id: rosso = indice area (1..N)
small=cv2.resize(lab.astype(np.uint8),(2200,850),interpolation=cv2.INTER_NEAREST)
rgb=np.zeros((850,2200,3),np.uint8); rgb[...,0]=small
Image.fromarray(rgb).save('/home/claude/inner-sea/assets/boards/aree.png')
print(len(out),'aree;',sum(len(o['adiacenti']) for o in out)//2,'adiacenze')
for o in out: print(o['nome_en'],o['bordi'],o['adiacenti'])
