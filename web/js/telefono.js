// Il telefono del giocatore di Inner Sea: entra nella stanza con il QR code, vede la sua mano e decide da qui.
// La mappa grande resta sullo schermo del tavolo (TV, tablet o computer). Con ?tv=1 la pagina fa da schermo
// leggero per i televisori che non aprono il gioco completo: mostra mappa, civiltà e cronaca, senza mani.
import { creaRete, RADICE, unisci } from './rete.js';

const q = new URLSearchParams(location.search);
const TV = q.get('tv') === '1';
const app = document.getElementById('app');
if (TV) document.body.classList.add('tv');

const COLORE = { rosso: '#b81f1a', verde: '#297a2e', blu: '#21459e', viola: '#803394', giallo: '#edc21f', marrone: '#784a24', arancio: '#e6731a', azzurro: '#4da8d9', barb: '#141414' };
const T = {
  it: {
    titolo: 'Inner Sea', entra: 'Entra', nome: 'Il tuo nome', codice: 'Codice della stanza', attendi: 'Collegamento...',
    nessunPosto: 'Sei collegato. Se chi ospita ha un posto «Telefono» libero, ti viene dato subito.',
    tocca: 'Tocca a te', aspetta: 'Tocca a %s', mano: 'La tua mano', investite: 'Carte in gioco', mappa: 'Mappa', cronaca: 'Cronaca',
    passa: 'Passa', basta: 'Basta così', nessuna: 'Nessuna', conferma: 'Conferma', talenti: 'Talenti', architetto: "Usa l'Architetto (costa 3)",
    pagato: 'Pagato %d su %d', perdi: 'Perdi %d dischi, ne salvi %d', inviata: 'Scelta inviata...', rifiutata: 'La scelta non è stata accettata: riprova.',
    pv: 'PV', tal: 'tal.', carte: 'carte', citta: 'città', pronti: 'pronti', epoca: 'Epoca', turno: 'Turno', fine: 'Partita finita', vince: 'Vince %s',
    costruisci: 'Costruisci %s', quanti: 'Quanti?', ricollega: 'Connessione persa: riprovo...',
    legenda: { S: 'Rimescola nel mazzo.', A: "Accantonala: torna nel mazzo a fine Epoca.", R: 'Rimuovila dal gioco.', D: 'Scartala quando non ha più dischi.' },
    gp: 'Grande personaggio',
    fasi: { preparazione: 'Preparazione', crescita: 'Crescita', carte: 'Carte', competizione: 'Competizione', resa: 'Resa dei conti', fine_epoca: "Fine dell'Epoca" },
    civ: { roma: 'Roma', cartagine: 'Cartagine', celtiberia: 'Celtiberia', gallia: 'Gallia', mauretania: 'Mauretania', micene: 'Micene', troia: 'Troia', fenicia: 'Fenicia', minosse: 'Minosse', egitto: 'Egitto', barb: 'Barbari' },
  },
  en: {
    titolo: 'Inner Sea', entra: 'Join', nome: 'Your name', codice: 'Room code', attendi: 'Connecting...',
    nessunPosto: 'You are connected. If the host has a free "Phone" seat, you get it right away.',
    tocca: 'Your turn', aspetta: "%s's turn", mano: 'Your hand', investite: 'Cards in play', mappa: 'Map', cronaca: 'Chronicle',
    passa: 'Pass', basta: "That's enough", nessuna: 'None', conferma: 'Confirm', talenti: 'Talents', architetto: 'Use the Architect (costs 3)',
    pagato: 'Paid %d of %d', perdi: 'Lose %d disks, save %d', inviata: 'Choice sent...', rifiutata: 'The choice was not accepted: try again.',
    pv: 'VP', tal: 'tal.', carte: 'cards', citta: 'cities', pronti: 'ready', epoca: 'Epoch', turno: 'Turn', fine: 'Game over', vince: '%s wins',
    costruisci: 'Build %s', quanti: 'How many?', ricollega: 'Connection lost: retrying...',
    legenda: { S: 'Shuffle back into the draw pile.', A: 'Set aside when played. Shuffle back at end of Epoch.', R: 'Remove from the game.', D: 'Discard when no disks remain.' },
    gp: 'Great Person',
    fasi: { preparazione: 'Setup', crescita: 'Growth', carte: 'Cards', competizione: 'Competition', resa: 'Reckoning', fine_epoca: 'End of Epoch' },
    civ: { roma: 'Rome', cartagine: 'Carthage', celtiberia: 'Celt-Iberia', gallia: 'Gaul', mauretania: 'Mauretania', micene: 'Mycenae', troia: 'Troy', fenicia: 'Phoenicia', minosse: 'Minos', egitto: 'Egypt', barb: 'Barbarians' },
  },
};
let L = T.it;
const fmt = (s, ...a) => { let i = 0; return s.replace(/%[sd]/g, () => String(a[i++])); };

let CARTE = {};
let MERAV = {};
let AREE = {};
let mappaImg = null;
let areeDati = null;
let rete = null;
let uid = '';
let codice = (q.get('s') || '').toUpperCase().slice(0, 4);
let nome = '';
try { nome = localStorage.getItem('innersea_nome') || ''; } catch (e) { /* ok */ }
let stato = null;     // {st, vista}
let dentro = false;
let inviata = -1;
let inviataQuando = 0;
let sel = {};         // scelte in corso: carte, talenti, dischi, architetto, numero
let selId = -1;
let grande = null;
let vista = { s: 1, x: 0, y: 0 };

function el(tag, attr, figli) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attr || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k === 'testo') e.textContent = v;
    else if (k === 'tocca') e.addEventListener('click', v);
    else if (k === 'classe') e.className = v;
    else e.setAttribute(k, v === true ? '' : v);
  }
  for (const f of figli || []) if (f) e.appendChild(typeof f === 'string' ? document.createTextNode(f) : f);
  return e;
}
const en = () => (stato?.vista?.lingua || 'it').startsWith('en');
const nomeCarta = (id) => (CARTE[id] ? (en() ? CARTE[id].nome_en : CARTE[id].nome) : '?');
const nomeMerav = (w) => (MERAV[w] ? (en() ? MERAV[w].nome_en : MERAV[w].nome) : '?');
const nomeArea = (a) => (AREE[a] ? (en() ? AREE[a].nome_en : AREE[a].nome) : a);
const civNome = (c) => L.civ[c] || c;
const colore = (st, c) => (c === 'barb' ? COLORE.barb : COLORE[st.civ?.[c]?.colore] || '#888');

async function caricaDati() {
  const [c, m] = await Promise.all([fetch('dati/carte.json').then((r) => r.json()), fetch('dati/mappa.json').then((r) => r.json())]);
  for (const x of c.fato) CARTE[x.id] = x;
  for (const x of c.meraviglie) MERAV[x.id] = x;
  for (const a of m.aree) AREE[a.id] = a;
  mappaImg = new Image();
  mappaImg.src = 'img/mappa.webp';
  const idImg = new Image();
  idImg.src = 'img/aree.png';
  idImg.onload = () => {
    const cv = document.createElement('canvas');
    cv.width = idImg.width; cv.height = idImg.height;
    const cx = cv.getContext('2d');
    cx.drawImage(idImg, 0, 0);
    areeDati = { w: cv.width, h: cv.height, d: cx.getImageData(0, 0, cv.width, cv.height).data };
  };
  mappaImg.onload = () => disegna();
}

// ---------------------------------------------------------------- carte
function carta(id, opz = {}) {
  const k = CARTE[id];
  if (!k) return el('div', { classe: 'carta' });
  const ev = k.evento;
  const d = el('div', { classe: 'carta' + (ev ? ' oriz' : '') + (opz.attiva ? ' attiva' : '') + (opz.scelta ? ' scelta' : '') + (opz.spenta ? ' spenta' : '') });
  const pad = String(id).padStart(3, '0');
  if (en()) {
    d.style.backgroundImage = `url(img/carte/${pad}.webp)`;
  } else {
    d.style.backgroundImage = `url(img/vuote/f${pad}.webp)`;
    if (!ev) {
      d.appendChild(el('div', { classe: 't', testo: k.nome.toUpperCase() }));
      if (k.grande_personaggio) d.appendChild(el('div', { classe: 'gp', testo: '[' + L.gp + ']' }));
      const top = (k.testo_y || 0.59) * 100 + 0.8;
      const c = el('div', { classe: 'c', testo: k.testo });
      c.style.top = top + '%';
      c.style.bottom = (k.legenda && k.legenda !== 'X') ? '14%' : '9.5%';
      d.appendChild(c);
      if (k.legenda && k.legenda !== 'X') d.appendChild(el('div', { classe: 'l', testo: L.legenda[k.legenda] }));
    } else {
      const t = el('div', { classe: 't', testo: k.nome.toUpperCase() });
      t.style.height = '16%'; t.style.left = '12%'; t.style.right = '5%';
      d.appendChild(t);
      const c = el('div', { classe: 'c', testo: k.testo });
      c.style.top = '28%'; c.style.right = '50%'; c.style.left = '3%'; c.style.bottom = '4%'; c.style.fontSize = '3.4cqw';
      d.appendChild(c);
    }
  }
  if (opz.inv) d.appendChild(el('div', { classe: 'inv', testo: String(opz.inv) }));
  // il testo lungo si rimpicciolisce finché sta nel riquadro della carta
  requestAnimationFrame(() => {
    for (const box of d.querySelectorAll('.c, .t')) {
      let f = parseFloat(getComputedStyle(box).fontSize);
      for (let i = 0; i < 30 && box.scrollHeight > box.clientHeight + 1 && f > 6; i++) { f *= 0.93; box.style.fontSize = f + 'px'; }
    }
  });
  let premuto = 0;
  d.addEventListener('pointerdown', () => { premuto = Date.now(); });
  d.addEventListener('click', () => {
    if (Date.now() - premuto > 450 || !opz.tocca) { grande = id; disegna(); return; }
    opz.tocca();
  });
  d.addEventListener('contextmenu', (e) => { e.preventDefault(); grande = id; disegna(); });
  return d;
}
function meraviglia(w, tocca) {
  const k = MERAV[w];
  const d = el('div', { classe: 'carta oriz merav attiva' });
  const pad = String(w).padStart(3, '0');
  d.style.backgroundImage = en() ? `url(img/meraviglie/${pad}.webp)` : `url(img/vuote/m${pad}.webp)`;
  if (!en()) {
    d.appendChild(el('div', { classe: 't', testo: k.nome.toUpperCase() }));
    d.appendChild(el('div', { classe: 'c', testo: k.testo }));
  }
  if (tocca) d.addEventListener('click', tocca);
  return d;
}

// ---------------------------------------------------------------- mappa
let canvas = null;
function disegnaMappa(cv, st, evid) {
  const W = cv.clientWidth * devicePixelRatio;
  const H = cv.clientHeight * devicePixelRatio;
  if (cv.width !== W || cv.height !== H) { cv.width = W; cv.height = H; }
  const cx = cv.getContext('2d');
  cx.fillStyle = '#0b1622';
  cx.fillRect(0, 0, W, H);
  if (!mappaImg?.complete) return;
  const base = Math.min(W / 4400, H / 1700);
  const s = base * vista.s;
  const ox = (W - 4400 * s) / 2 + vista.x * devicePixelRatio;
  const oy = (H - 1700 * s) / 2 + vista.y * devicePixelRatio;
  cv._t = { s, ox, oy };
  cx.drawImage(mappaImg, ox, oy, 4400 * s, 1700 * s);
  // aree da scegliere
  if (evid && evid.length) {
    cx.fillStyle = 'rgba(0,0,0,0.28)';
    cx.fillRect(0, 0, W, H);
    for (const a of evid) {
      const A = AREE[a];
      if (!A) continue;
      cx.beginPath();
      cx.arc(ox + A.centro[0] * s, oy + A.centro[1] * s, Math.max(10, A.raggio * s * 0.6), 0, Math.PI * 2);
      cx.fillStyle = 'rgba(255, 214, 110, 0.45)';
      cx.fill();
      cx.lineWidth = 3;
      cx.strokeStyle = '#ffd66e';
      cx.stroke();
    }
  }
  const r = Math.max(5, 24 * s);
  for (const a of Object.keys(st.area || {})) {
    const A = AREE[a];
    if (!A) continue;
    const fz = Object.entries(st.area[a]).filter(([, n]) => n > 0);
    const bi = st.bianchi?.[a] || {};
    fz.forEach(([f, n], i) => {
      const x = ox + (A.centro[0] + (i - (fz.length - 1) / 2) * 56) * s;
      const y = oy + (A.centro[1] + 10) * s;
      for (let j = 0; j < Math.min(n, 5); j++) {
        cx.beginPath();
        cx.ellipse(x, y - j * r * 0.42, r, r * 0.55, 0, 0, Math.PI * 2);
        cx.fillStyle = colore(st, f);
        cx.fill();
        cx.strokeStyle = 'rgba(0,0,0,.6)';
        cx.lineWidth = 1;
        cx.stroke();
      }
      const nb = bi[f] || 0;
      if (n >= 3 || nb) {
        cx.font = `bold ${Math.max(11, r * 1.1)}px Cinzel, serif`;
        cx.lineWidth = 4; cx.strokeStyle = '#000';
        const t = nb ? `${n}+${nb}` : String(n);
        cx.strokeText(t, x + r, y - Math.min(n, 5) * r * 0.42);
        cx.fillStyle = '#fff';
        cx.fillText(t, x + r, y - Math.min(n, 5) * r * 0.42);
      }
    });
  }
}
function areaToccata(cv, ev) {
  if (!areeDati || !cv._t) return '';
  const rc = cv.getBoundingClientRect();
  const px = ((ev.clientX - rc.left) * devicePixelRatio - cv._t.ox) / cv._t.s;
  const py = ((ev.clientY - rc.top) * devicePixelRatio - cv._t.oy) / cv._t.s;
  if (px < 0 || py < 0 || px >= 4400 || py >= 1700) return '';
  const ix = Math.floor(px * areeDati.w / 4400);
  const iy = Math.floor(py * areeDati.h / 1700);
  const k = areeDati.d[(iy * areeDati.w + ix) * 4];
  for (const a of Object.values(AREE)) if (a.colore === k) return a.id;
  return '';
}
function mappa(st, evid, tocca) {
  const box = el('div', { classe: 'mappa' });
  const cv = el('canvas');
  box.appendChild(cv);
  canvas = cv;
  // pan e zoom col tocco: un dito sposta, due dita ingrandiscono; staccando le dita la mappa non salta
  const dita = new Map();
  let d0 = 0; let s0 = 1; let mosso = 0;
  cv.addEventListener('pointerdown', (e) => { cv.setPointerCapture(e.pointerId); dita.set(e.pointerId, { x: e.clientX, y: e.clientY }); mosso = 0; if (dita.size === 2) { const [a, b] = [...dita.values()]; d0 = Math.hypot(a.x - b.x, a.y - b.y); s0 = vista.s; } });
  cv.addEventListener('pointermove', (e) => {
    if (!dita.has(e.pointerId)) return;
    const p = dita.get(e.pointerId);
    const dx = e.clientX - p.x; const dy = e.clientY - p.y;
    dita.set(e.pointerId, { x: e.clientX, y: e.clientY });
    if (dita.size === 1) { vista.x += dx; vista.y += dy; mosso += Math.abs(dx) + Math.abs(dy); }
    else if (dita.size === 2) { const [a, b] = [...dita.values()]; const d = Math.hypot(a.x - b.x, a.y - b.y); if (d0 > 10) vista.s = Math.min(5, Math.max(1, s0 * d / d0)); mosso = 99; }
    disegnaMappa(cv, st, evid);
  });
  const su = (e) => {
    if (dita.size === 1 && mosso < 10 && tocca) { const a = areaToccata(cv, e); if (a) tocca(a); }
    dita.delete(e.pointerId);
    if (dita.size === 1) { const [p] = dita.keys(); dita.set(p, dita.get(p)); }
  };
  cv.addEventListener('pointerup', su);
  cv.addEventListener('pointercancel', (e) => dita.delete(e.pointerId));
  cv.addEventListener('wheel', (e) => { e.preventDefault(); vista.s = Math.min(5, Math.max(1, vista.s * (e.deltaY < 0 ? 1.12 : 0.89))); disegnaMappa(cv, st, evid); }, { passive: false });
  requestAnimationFrame(() => disegnaMappa(cv, st, evid));
  return box;
}

// ---------------------------------------------------------------- invio
function invia(v) {
  const a = stato.st.attesa;
  inviata = a.id;
  inviataQuando = Date.now();
  rete.push(`${RADICE}/${codice}/acts`, { s: uid, k: 'r', v: JSON.stringify({ id: a.id, v }) });
  disegna();
  setTimeout(() => disegna(), 5000);
}

// ---------------------------------------------------------------- schermate
function mioPosto() {
  const pu = stato?.vista?.posti_uid || {};
  for (const [p, u] of Object.entries(pu)) if (u === uid) return Number(p);
  return -1;
}
function postoDi(st, chi) {
  if (String(chi).startsWith('posto:')) return Number(String(chi).slice(6));
  return st.civ?.[chi]?.posto ?? -1;
}
function miaCiv(st, posto) {
  for (const [c, C] of Object.entries(st.civ || {})) if (C.posto === posto) return c;
  return '';
}

function accesso() {
  app.replaceChildren();
  app.appendChild(el('h1', { testo: 'Ancient Civilizations of the Inner Sea' }));
  const box = el('div', { classe: 'box' });
  const c = el('input', { placeholder: L.codice, maxlength: '4', value: codice });
  const n = el('input', { placeholder: L.nome, maxlength: '16', value: nome });
  box.append(el('p', { testo: L.codice }), c, el('p', { testo: L.nome }), n,
    el('p', {}, [el('button', { classe: 'oro', testo: L.entra, tocca: () => { codice = c.value.trim().toUpperCase(); nome = n.value.trim() || 'Giocatore'; entra(); } })]));
  app.appendChild(box);
}

async function entra() {
  try { localStorage.setItem('innersea_nome', nome); } catch (e) { /* ok */ }
  app.replaceChildren(el('h1', { testo: L.attendi }));
  try {
    if (!rete) { rete = creaRete(); uid = await rete.init(); rete.onConnessione = (ok) => { if (!ok) mostraAvviso(L.ricollega); else mostraAvviso(''); }; }
    if (!TV) await rete.set(`${RADICE}/${codice}/seats/${uid}`, { uid, name: nome.slice(0, 16) });
    dentro = true;
    rete.on(`${RADICE}/${codice}/game`, (v) => {
      const j = unisci(v);
      if (!j) return;
      try { stato = JSON.parse(j); } catch (e) { return; }
      L = en() ? T.en : T.it;
      disegna();
    });
    disegna();
  } catch (e) {
    app.replaceChildren(el('div', { classe: 'box errore', testo: String(e?.message || e) }));
  }
}
let avviso = '';
function mostraAvviso(t) { avviso = t; disegna(); }

function testa(st, c) {
  const C = st.civ[c];
  return el('div', { classe: 'testa' }, [
    el('img', { src: `img/emblemi/emblema_${c}.png`, alt: '' }),
    el('div', {}, [el('div', { classe: 'nome', testo: civNome(c) }),
      el('div', { classe: 'info', testo: `${C.pv} ${L.pv} · ${C.tesoro} ${L.tal} · ${C.pronti} ${L.pronti} · ${L.epoca} ${st.epoca} · ${L.turno} ${st.turno} · ${L.fasi[st.fase] || st.fase}` })]),
  ]);
}
function civiltà(st) {
  const chi = st.attesa?.chi;
  return el('div', { classe: 'civs' }, (st.ordine || []).map((c) => el('div', { classe: 'civ' + (c === chi ? ' agisce' : '') }, [
    el('img', { src: `img/emblemi/emblema_${c}.png`, alt: '' }),
    el('span', { testo: `${civNome(c)} ${st.civ[c].pv} ${L.pv} · ${st.civ[c].mano.length} ${L.carte}` })])));
}

function disegna() {
  if (!dentro) { accesso(); return; }
  app.replaceChildren();
  if (avviso) app.appendChild(el('div', { classe: 'box errore', testo: avviso }));
  if (!stato) { app.appendChild(el('div', { classe: 'box', testo: L.attendi })); return; }
  const st = stato.st;
  const posto = mioPosto();
  if (TV || posto < 0) {
    if (!TV) app.appendChild(el('div', { classe: 'box', testo: L.nessunPosto }));
    app.appendChild(civiltà(st));
    app.appendChild(mappa(st, [], null));
    if (stato.vista?.attesa_testo) app.appendChild(el('div', { classe: 'box' }, [el('div', { classe: 'titolo', testo: civNome(st.attesa?.chi) || '' }), stato.vista.attesa_testo]));
    app.appendChild(el('div', { classe: 'reg' }, (stato.vista?.registro || []).slice(-8).map((r) => el('div', { testo: r }))));
    return;
  }
  const c = miaCiv(st, posto);
  if (c) app.appendChild(testa(st, c));
  if (st.fine) {
    const cl = st.classifica || [];
    app.appendChild(el('div', { classe: 'box decidi' }, [el('div', { classe: 'titolo', testo: L.fine }),
      cl.length ? fmt(L.vince, civNome(cl[0].civ)) : '', el('div', {}, cl.map((x, i) => el('div', { testo: `${i + 1}. ${civNome(x.civ)} · ${x.pv} ${L.pv}` })))]));
  }
  const a = st.attesa || {};
  const mia = a.chi !== undefined && postoDi(st, a.chi) === posto && !st.fine;
  if (a.id !== selId) { sel = { carte: [], t: 0, dischi: {}, arch: false, n: a.extra?.min || 0 }; selId = a.id; }
  let attiveMano = [];
  let toccaMano = null;
  let evid = [];
  let toccaMappa = null;
  if (mia) {
    const box = el('div', { classe: 'box decidi' });
    box.appendChild(el('div', { classe: 'titolo', testo: L.tocca }));
    box.appendChild(el('div', { testo: stato.vista.attesa_testo || '' }));
    if (inviata === a.id) {
      box.appendChild(el('p', { classe: 'nota', testo: Date.now() - inviataQuando > 4500 ? L.rifiutata : L.inviata }));
      if (Date.now() - inviataQuando > 4500) inviata = -1;
    } else {
      decisione(st, a, box, (x) => { attiveMano = x.attive || []; toccaMano = x.tocca || null; evid = x.evid || []; toccaMappa = x.toccaMappa || null; });
    }
    app.appendChild(box);
  } else if (a.chi !== undefined && !st.fine) {
    const p = postoDi(st, a.chi);
    const chiNome = st.civ?.[a.chi] ? civNome(a.chi) : (st.posti?.[p]?.nome || '');
    app.appendChild(el('div', { classe: 'box', testo: fmt(L.aspetta, chiNome) }));
  }
  // mano
  if (c) {
    const C = st.civ[c];
    app.appendChild(el('h2', { testo: L.mano }));
    const m = el('div', { classe: 'mano' });
    for (const id of C.mano) {
      const att = attiveMano.includes(id);
      m.appendChild(carta(id, { attiva: att, scelta: (sel.carte || []).includes(id), spenta: attiveMano.length > 0 && !att, tocca: att && toccaMano ? () => toccaMano(id) : null }));
    }
    app.appendChild(m);
    const inv = Object.entries(C.invest || {});
    if (inv.length) {
      app.appendChild(el('h2', { testo: L.investite }));
      app.appendChild(el('div', { classe: 'mano' }, inv.map(([id, n]) => carta(Number(id), { inv: n }))));
    }
  }
  app.appendChild(el('h2', { testo: L.mappa }));
  app.appendChild(mappa(st, evid, toccaMappa));
  app.appendChild(civiltà(st));
  app.appendChild(el('h2', { testo: L.cronaca }));
  app.appendChild(el('div', { classe: 'reg' }, (stato.vista?.registro || []).slice(-10).reverse().map((r) => el('div', { testo: r }))));
  if (grande !== null) {
    const g = el('div', { classe: 'grande', tocca: () => { grande = null; disegna(); } }, [carta(grande)]);
    app.appendChild(g);
  }
}

function pulsante(t, f, cl) { return el('button', { classe: cl || '', testo: t, tocca: f }); }
function stepper(nomeS, val, piu, meno) {
  return el('div', { classe: 'riga' }, [el('span', { testo: nomeS }), el('span', { classe: 'stepper' }, [pulsante('-', meno), el('b', { testo: String(val) }), pulsante('+', piu)])]);
}
const soloAree = (opz) => opz.some((o) => o !== '') && opz.every((o) => o === '' || AREE[o]);

function decisione(st, a, box, imposta) {
  const et = stato.vista.etichette || [];
  const opz = a.opz || [];
  const civ = a.chi;
  const ridisegna = () => disegna();
  if (a.tipo === 'opzione' && a.msg === 'msg_turno_carte') {
    const carte = opz.filter((o) => String(o).startsWith('carta:')).map((o) => Number(String(o).slice(6)));
    const merav = opz.filter((o) => String(o).startsWith('merav:')).map((o) => Number(String(o).slice(6)));
    imposta({ attive: carte, tocca: (id) => invia('carta:' + id) });
    box.appendChild(pulsante(L.passa, () => invia('passa'), 'oro'));
    if (merav.length) {
      const g = el('div', { classe: 'mano' });
      for (const w of merav) g.appendChild(meraviglia(w, () => invia('merav:' + w)));
      box.appendChild(g);
    }
    return;
  }
  if ((a.tipo === 'opzione' && soloAree(opz)) || a.tipo === 'area') {
    const aree = opz.filter((o) => o !== '');
    imposta({ evid: aree, toccaMappa: (x) => { if (aree.includes(x)) invia(x); } });
    if (opz.includes('')) box.appendChild(pulsante(L.basta, () => invia('')));
    const r = el('div');
    aree.slice().sort((x, y) => nomeArea(x).localeCompare(nomeArea(y))).forEach((x) => r.appendChild(pulsante(nomeArea(x), () => invia(x))));
    box.appendChild(r);
    return;
  }
  if (a.tipo === 'opzione') {
    opz.forEach((o, i) => box.appendChild(pulsante(et[i] || String(o), () => invia(o))));
    return;
  }
  if (a.tipo === 'carta') {
    const ids = opz.filter((o) => Number(o) > 0).map(Number);
    if (opz.includes(0)) box.appendChild(pulsante(L.nessuna, () => invia(0)));
    const C = st.civ[civ];
    if (C && ids.every((id) => C.mano.includes(id))) imposta({ attive: ids, tocca: (id) => invia(id) });
    else { const g = el('div', { classe: 'mano' }); ids.forEach((id) => g.appendChild(carta(id, { attiva: true, tocca: () => invia(id) }))); box.appendChild(g); }
    return;
  }
  if (a.tipo === 'carte') {
    const mn = a.extra?.min ?? 0; const mx = a.extra?.max ?? 99;
    const cambia = (id) => { const i = sel.carte.indexOf(id); if (i >= 0) sel.carte.splice(i, 1); else if (sel.carte.length < mx) sel.carte.push(id); ridisegna(); };
    const C = st.civ[civ];
    if (C && opz.every((id) => C.mano.includes(id))) imposta({ attive: opz, tocca: cambia });
    else { const g = el('div', { classe: 'mano' }); opz.forEach((id) => g.appendChild(carta(id, { attiva: true, scelta: sel.carte.includes(id), tocca: () => cambia(id) }))); box.appendChild(g); }
    const b = pulsante(`${L.conferma} (${sel.carte.length}/${mx < 99 ? mx : opz.length})`, () => invia(sel.carte.slice()), 'oro');
    b.disabled = sel.carte.length < mn || sel.carte.length > mx;
    box.appendChild(b);
    return;
  }
  if (a.tipo === 'perdita') {
    const n = a.extra.n; const tes = a.extra.tesoro;
    if (a.extra.area) imposta({ evid: [a.extra.area] });
    if (tes > 0) box.appendChild(stepper(L.talenti, sel.t, () => { sel.t = Math.min(tes, n - sel.carte.length, sel.t + 1); ridisegna(); }, () => { sel.t = Math.max(0, sel.t - 1); ridisegna(); }));
    const prev = imposta;
    prev({ evid: a.extra.area ? [a.extra.area] : [], attive: a.extra.mano, tocca: (id) => { const i = sel.carte.indexOf(id); if (i >= 0) sel.carte.splice(i, 1); else if (sel.carte.length + sel.t < n) sel.carte.push(id); ridisegna(); } });
    const salvi = sel.t + sel.carte.length;
    box.appendChild(pulsante(fmt(L.perdi, n - salvi, salvi), () => invia({ t: sel.t, c: sel.carte.slice() }), 'oro'));
    return;
  }
  if (a.tipo === 'paga_merav') {
    const C = st.civ[civ];
    const costo = sel.arch ? 3 : 5;
    const mie = Object.keys(st.area).filter((x) => (st.area[x][civ] || 0) > 0).sort((x, y) => nomeArea(x).localeCompare(nomeArea(y)));
    imposta({ evid: mie, toccaMappa: (x) => { if ((sel.dischi[x] || 0) < (st.area[x]?.[civ] || 0)) { sel.dischi[x] = (sel.dischi[x] || 0) + 1; ridisegna(); } },
      attive: C.mano.filter((id) => !(sel.arch && id === 95)), tocca: (id) => { const i = sel.carte.indexOf(id); if (i >= 0) sel.carte.splice(i, 1); else sel.carte.push(id); ridisegna(); } });
    for (const x of mie) box.appendChild(stepper(nomeArea(x), sel.dischi[x] || 0, () => { sel.dischi[x] = Math.min(st.area[x][civ], (sel.dischi[x] || 0) + 1); ridisegna(); }, () => { sel.dischi[x] = Math.max(0, (sel.dischi[x] || 0) - 1); ridisegna(); }));
    if (C.tesoro > 0) box.appendChild(stepper(L.talenti, sel.t, () => { sel.t = Math.min(C.tesoro, sel.t + 1); ridisegna(); }, () => { sel.t = Math.max(0, sel.t - 1); ridisegna(); }));
    if (C.mano.includes(95)) box.appendChild(pulsante(L.architetto, () => { sel.arch = !sel.arch; sel.carte = sel.carte.filter((id) => id !== 95); ridisegna(); }, sel.arch ? 'scelto' : ''));
    const dischi = [];
    for (const [x, k] of Object.entries(sel.dischi)) for (let i = 0; i < k; i++) dischi.push(x);
    const tot = dischi.length + sel.t + sel.carte.length;
    box.appendChild(el('p', { testo: fmt(L.pagato, tot, costo) }));
    const b = pulsante(L.conferma, () => invia({ dischi, t: sel.t, c: sel.carte.slice(), architetto: sel.arch }), 'oro');
    b.disabled = tot !== costo || dischi.length < (sel.arch ? 1 : 2);
    box.appendChild(b);
    return;
  }
  if (a.tipo === 'numero') {
    const mn = a.extra.min; const mx = a.extra.max;
    box.appendChild(stepper(L.quanti, sel.n, () => { sel.n = Math.min(mx, sel.n + 1); ridisegna(); }, () => { sel.n = Math.max(mn, sel.n - 1); ridisegna(); }));
    box.appendChild(pulsante(L.conferma, () => invia(sel.n), 'oro'));
    return;
  }
  opz.forEach((o, i) => box.appendChild(pulsante(et[i] || String(o), () => invia(o))));
}

window.addEventListener('resize', () => { if (canvas && stato) disegnaMappa(canvas, stato.st, []); });
caricaDati().then(() => { if (codice && (nome || TV)) entra(); else disegna(); });
