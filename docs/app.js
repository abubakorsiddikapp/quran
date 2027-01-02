import { initializeApp } from 'https://www.gstatic.com/firebasejs/10.14.1/firebase-app.js';
import { getAuth, signInWithEmailAndPassword, onAuthStateChanged, signOut } from 'https://www.gstatic.com/firebasejs/10.14.1/firebase-auth.js';
import {
  getFirestore, collection, doc, getDoc, getDocs, setDoc, addDoc, updateDoc, deleteDoc,
  query, orderBy, limit, where, getCountFromServer, serverTimestamp, Timestamp, documentId,
} from 'https://www.gstatic.com/firebasejs/10.14.1/firebase-firestore.js';
import { firebaseConfig } from './firebase-config.js';

// ---------- ছোট সাহায্যকারী ----------
const app = document.getElementById('app');
function h(tag, attrs, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (v === false || v == null) continue;
    if (k === 'class') el.className = v;
    else if (k.startsWith('on')) el.addEventListener(k.slice(2).toLowerCase(), v);
    else if (k === 'value') el.value = v;
    else if (k === 'checked') el.checked = !!v;
    else el.setAttribute(k, v === true ? '' : v);
  }
  for (const kid of kids.flat()) {
    if (kid == null || kid === false) continue;
    el.append(kid.nodeType ? kid : document.createTextNode(String(kid)));
  }
  return el;
}
function toast(msg, err) {
  const t = document.getElementById('toast');
  const d = h('div', { class: err ? 'err' : '' }, msg);
  t.append(d);
  setTimeout(() => d.remove(), 3200);
}
const fmtDate = (ts) => (ts && ts.toDate ? ts.toDate().toLocaleString('bn-BD') : '');
const n = (x) => Number(x || 0).toLocaleString('bn-BD');
const slug = (s) => s.toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '');
function setPath(obj, path, val) {
  const parts = path.split('.');
  let o = obj;
  parts.slice(0, -1).forEach((p) => (o = o[p] = o[p] || {}));
  o[parts.at(-1)] = val;
}
function getPath(obj, path) {
  return path.split('.').reduce((o, p) => (o == null ? undefined : o[p]), obj);
}
async function guard(fn) {
  try { return await fn(); } catch (e) { console.error(e); toast('ত্রুটি: ' + (e.message || e), true); }
}

// ---------- Firebase ----------
if (firebaseConfig.apiKey.startsWith('PASTE_')) {
  app.append(h('div', { class: 'center' }, h('div', { class: 'login' },
    h('h1', {}, 'কনফিগ বাকি'),
    h('p', {}, 'docs/firebase-config.js ফাইলে আপনার Firebase Web app এর মান বসান, তারপর পেজ রিফ্রেশ করুন.'))));
  throw new Error('firebase config missing');
}
const fb = initializeApp(firebaseConfig);
const auth = getAuth(fb);
const db = getFirestore(fb);
let me = null;

// ---------- মডাল ফর্ম ----------
function openForm({ title, fields, values = {}, saveText = 'সংরক্ষণ', extra }) {
  return new Promise((resolve) => {
    const inputs = {};
    const labels = fields.map((f) => {
      const v = values[f.key];
      let input;
      if (f.type === 'textarea') { input = h('textarea', { rows: f.rows || 4 }); input.value = v ?? f.default ?? ''; }
      else if (f.type === 'select') {
        input = h('select', {}, ...f.options.map((o) => h('option', { value: o.value ?? o }, o.label ?? o)));
        input.value = v ?? f.default ?? '';
      } else if (f.type === 'checkbox') { input = h('input', { type: 'checkbox' }); input.checked = v === undefined ? !!f.default : !!v; }
      else if (f.type === 'number') { input = h('input', { type: 'number' }); input.value = v ?? f.default ?? 0; }
      else {
        input = h('input', { type: 'text', list: f.list ? 'dl_' + f.key : null });
        input.value = v ?? f.default ?? '';
        if (f.readonly) input.setAttribute('readonly', '');
      }
      inputs[f.key] = input;
      const dl = f.list ? h('datalist', { id: 'dl_' + f.key }, ...f.list.map((o) => h('option', { value: o }))) : null;
      return h('label', { class: 'fld' }, h('span', {}, f.label), input, dl, f.help ? h('small', {}, f.help) : null);
    });
    const close = (val) => { bg.remove(); resolve(val); };
    const save = h('button', { class: 'btn', onclick: () => {
      const out = {};
      for (const f of fields) {
        const el = inputs[f.key];
        let val;
        if (f.type === 'checkbox') val = el.checked;
        else if (f.type === 'number') val = Number(el.value || 0);
        else val = el.value.trim();
        if (f.required && (val === '' || val == null)) { toast(`"${f.label}" দিন`, true); return; }
        out[f.key] = val;
      }
      close(out);
    } }, saveText);
    const bg = h('div', { class: 'modalbg' }, h('div', { class: 'modal' },
      h('h3', {}, title), ...labels, extra || null,
      h('div', { class: 'row' }, save, h('button', { class: 'btn ghost', onclick: () => close(null) }, 'বাতিল'))));
    document.body.append(bg);
  });
}

// ---------- সাধারণ কালেকশন ম্যানেজার ----------
async function collectionPage(root, cfg) {
  root.replaceChildren(h('h2', {}, cfg.title), h('p', { class: 'desc' }, cfg.desc || ''));
  const box = h('div', { class: 'card' });
  root.append(box);
  async function load() {
    box.replaceChildren('লোড হচ্ছে...');
    const q = cfg.where ? query(collection(db, cfg.col), where(...cfg.where)) : collection(db, cfg.col);
    const snap = await getDocs(q);
    let rows = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
    if (cfg.sort) rows.sort(cfg.sort);
    const head = h('div', { class: 'row sp' }, h('b', {}, `মোট ${n(rows.length)}টি`),
      cfg.canAdd === false ? null : h('button', { class: 'btn gold', onclick: () => edit(null) }, '+ নতুন যোগ করুন'));
    const table = h('table', {},
      h('tr', {}, ...cfg.columns.map((c) => h('th', {}, c.label)), h('th', {}, '')),
      ...rows.map((r) => h('tr', {},
        ...cfg.columns.map((c) => h('td', {}, c.render ? c.render(r) : String(r[c.key] ?? '').slice(0, 120))),
        h('td', { class: 'row' },
          cfg.fields ? h('button', { class: 'btn ghost sm', onclick: () => edit(r) }, 'সম্পাদনা') : null,
          cfg.canDelete === false ? null : h('button', { class: 'btn bad sm', onclick: () => remove(r) }, 'মুছুন')))));
    box.replaceChildren(head, h('div', { class: 'tbl' }, rows.length ? table : h('p', { class: 'desc' }, 'এখনো কিছু নেই।')));
  }
  async function edit(r) {
    const vals = await openForm({ title: r ? 'সম্পাদনা' : 'নতুন যোগ', fields: cfg.fields, values: r || cfg.newDefaults || {} });
    if (!vals) return;
    await guard(async () => {
      if (cfg.extraData) Object.assign(vals, cfg.extraData);
      if (r) await updateDoc(doc(db, cfg.col, r.id), vals);
      else await addDoc(collection(db, cfg.col), { ...vals, createdAt: serverTimestamp() });
      toast('সংরক্ষিত হয়েছে');
      load();
    });
  }
  async function remove(r) {
    if (!confirm('সত্যিই মুছবেন?')) return;
    await guard(async () => { await deleteDoc(doc(db, cfg.col, r.id)); toast('মুছে ফেলা হয়েছে'); load(); });
  }
  await guard(load);
}

// ---------- কনফিগ ফর্ম (config/app) ----------
async function configPage(root, { title, desc, sections }) {
  root.replaceChildren(h('h2', {}, title), h('p', { class: 'desc' }, desc || ''));
  const snap = await getDoc(doc(db, 'config', 'app'));
  const cur = snap.exists() ? snap.data() : {};
  const inputs = {};
  const cards = sections.map((s) => h('div', { class: 'card' }, h('h3', { style: 'margin-top:0' }, s.title), s.note ? h('p', { class: 'desc' }, s.note) : null,
    ...s.fields.map((f) => {
      const v = getPath(cur, f.path);
      let input;
      if (f.type === 'checkbox') { input = h('input', { type: 'checkbox' }); input.checked = v === undefined ? !!f.default : !!v; return inputs[f.path] = input, h('label', { class: 'chk' }, input, f.label); }
      if (f.type === 'booklist') {
        // সেভ করা বই + ডিফল্ট বই (যেটা তালিকায় নেই) মিলিয়ে দেখানো হয়
        const saved = Array.isArray(v) ? v : [];
        const ids = new Set(saved.map((b) => b.id || b.ben));
        const books = [...saved, ...f.default.filter((b) => !ids.has(b.id))].map((b) => ({ ...b }));
        const box = h('div', { class: 'fld' }, h('span', {}, f.label));
        const draw = () => {
          box.replaceChildren(h('span', {}, f.label), ...books.map((b, i) => h('div', { style: 'display:flex;align-items:center;gap:10px;padding:8px 0;border-bottom:1px solid var(--line)' },
            h('b', { style: 'flex:1;' + (b.hidden ? 'opacity:.5;text-decoration:line-through' : '') }, b.name || b.id),
            h('small', {}, b.hidden ? 'লুকানো' : 'দেখানো হচ্ছে'),
            h('button', { class: 'btn sm ' + (b.hidden ? '' : 'bad'), type: 'button', onclick: () => { b.hidden = !b.hidden; draw(); } }, b.hidden ? 'আবার রাখুন' : 'লুকান'))));
        };
        draw();
        inputs[f.path] = { getBooks: () => books };
        return box;
      }
      if (f.type === 'lessons') {
        const items = (Array.isArray(v) ? v : []).map((x) => ({ title: x.title || '', text: x.text || '' }));
        const box = h('div', { class: 'fld' }, h('span', {}, f.label));
        const draw = () => {
          box.replaceChildren(h('span', {}, f.label), ...items.map((it, i) => h('div', { style: 'border:1px solid var(--line);border-radius:12px;padding:10px;margin:8px 0' },
            h('b', {}, `${i + 1}. `), (() => { const t = h('input', { type: 'text', placeholder: 'পাঠের শিরোনাম' }); t.value = it.title; t.oninput = () => { it.title = t.value; }; return t; })(),
            (() => { const a = h('textarea', { rows: 6, placeholder: 'পাঠের লেখা' }); a.value = it.text; a.oninput = () => { it.text = a.value; }; return a; })(),
            h('div', { class: 'row' },
              h('button', { class: 'btn ghost sm', type: 'button', onclick: () => { if (i > 0) { [items[i - 1], items[i]] = [items[i], items[i - 1]]; draw(); } } }, '↑ উপরে'),
              h('button', { class: 'btn ghost sm', type: 'button', onclick: () => { if (i < items.length - 1) { [items[i + 1], items[i]] = [items[i], items[i + 1]]; draw(); } } }, '↓ নিচে'),
              h('button', { class: 'btn bad sm', type: 'button', onclick: () => { items.splice(i, 1); draw(); } }, 'মুছুন')))),
            h('button', { class: 'btn gold sm', type: 'button', onclick: () => { items.push({ title: '', text: '' }); draw(); } }, '+ নতুন পাঠ যোগ করুন'));
        };
        draw();
        inputs[f.path] = { getLessons: () => items };
        return box;
      }
      if (f.type === 'tasbihlist') {
        // সেভ করা তালিকা থাকলে সেটা, না থাকলে অ্যাপের ডিফল্ট তালিকা (যাতে বদলানো/মোছা/বন্ধ করা যায়)
        const src = Array.isArray(v) ? v : f.default;
        const items = src.map((x) => ({ id: x.id || ('a' + Math.random().toString(36).slice(2, 9)), ar: x.ar || '', bn: x.bn || '', meaning: x.meaning || '', target: Number(x.target) || 33, enabled: x.enabled !== false }));
        const box = h('div', { class: 'fld' }, h('span', {}, f.label));
        const draw = () => {
          const tx = (it, k, ph, type) => { const e = h('input', { type: type || 'text', placeholder: ph }); e.value = it[k]; e.oninput = () => { it[k] = type === 'number' ? Number(e.value || 0) : e.value; }; return e; };
          box.replaceChildren(h('span', {}, f.label), ...items.map((it, i) => h('div', { style: 'border:1px solid var(--line);border-radius:12px;padding:10px;margin:8px 0;' + (it.enabled ? '' : 'opacity:.6') },
            h('b', {}, `${i + 1}. `),
            tx(it, 'bn', 'নাম (বাংলা) — যেমন: সুবহানাল্লাহ'), tx(it, 'ar', 'আরবি লেখা (ঐচ্ছিক)'), tx(it, 'meaning', 'অর্থ (ঐচ্ছিক)'), tx(it, 'target', 'লক্ষ্য (কতবার)', 'number'),
            h('label', { class: 'chk' }, (() => { const c = h('input', { type: 'checkbox' }); c.checked = it.enabled; c.onchange = () => { it.enabled = c.checked; draw(); }; return c; })(), it.enabled ? 'অ্যাপে দেখানো হচ্ছে' : 'বন্ধ (অ্যাপে দেখাবে না)'),
            h('div', { class: 'row' },
              h('button', { class: 'btn ghost sm', type: 'button', onclick: () => { if (i > 0) { [items[i - 1], items[i]] = [items[i], items[i - 1]]; draw(); } } }, '↑ উপরে'),
              h('button', { class: 'btn ghost sm', type: 'button', onclick: () => { if (i < items.length - 1) { [items[i + 1], items[i]] = [items[i], items[i + 1]]; draw(); } } }, '↓ নিচে'),
              h('button', { class: 'btn bad sm', type: 'button', onclick: () => { items.splice(i, 1); draw(); } }, 'মুছুন')))),
            h('button', { class: 'btn gold sm', type: 'button', onclick: () => { items.push({ id: 'a' + Date.now().toString(36), ar: '', bn: '', meaning: '', target: 33, enabled: true }); draw(); } }, '+ নতুন তাসবীহ যোগ করুন'));
        };
        draw();
        inputs[f.path] = { getTasbih: () => items };
        return box;
      }
      if (f.type === 'edulist') {
        const items = (Array.isArray(v) ? v : []).map((x) => ({ level: x.level || '', degree: x.degree || '', institute: x.institute || '', period: x.period || '' }));
        const box = h('div', { class: 'fld' }, h('span', {}, f.label));
        const draw = () => {
          const tx = (it, k, ph) => { const e = h('input', { type: 'text', placeholder: ph }); e.value = it[k]; e.oninput = () => { it[k] = e.value; }; return e; };
          box.replaceChildren(h('span', {}, f.label), ...items.map((it, i) => h('div', { style: 'border:1px solid var(--line);border-radius:12px;padding:10px;margin:8px 0' },
            h('b', {}, `${i + 1}. শিক্ষাগত যোগ্যতা`),
            tx(it, 'level', 'সংক্ষিপ্ত নাম (যেমন: MA, BSS, HSC, SSC)'), tx(it, 'degree', 'ডিগ্রির পূর্ণ নাম (যেমন: স্নাতকোত্তর)'),
            tx(it, 'institute', 'প্রতিষ্ঠানের নাম'), tx(it, 'period', 'সময় (যেমন: 2020 অথবা 2011-2012)'),
            h('div', { class: 'row' },
              h('button', { class: 'btn ghost sm', type: 'button', onclick: () => { if (i > 0) { [items[i - 1], items[i]] = [items[i], items[i - 1]]; draw(); } } }, '↑ উপরে'),
              h('button', { class: 'btn ghost sm', type: 'button', onclick: () => { if (i < items.length - 1) { [items[i + 1], items[i]] = [items[i], items[i + 1]]; draw(); } } }, '↓ নিচে'),
              h('button', { class: 'btn bad sm', type: 'button', onclick: () => { items.splice(i, 1); draw(); } }, 'মুছুন')))),
            h('button', { class: 'btn gold sm', type: 'button', onclick: () => { items.push({ level: '', degree: '', institute: '', period: '' }); draw(); } }, '+ নতুন যোগ্যতা যোগ করুন'));
        };
        draw();
        inputs[f.path] = { getEdu: () => items };
        return box;
      }
      if (f.type === 'houseads') {
        const items = (Array.isArray(v) ? v : []).map((x) => ({ title: x.title || '', text: x.text || '', imageUrl: x.imageUrl || '', link: x.link || '', button: x.button || '', slots: x.slots || 'all', until: x.until || '', active: x.active !== false }));
        const box = h('div', { class: 'fld' }, h('span', {}, f.label));
        const draw = () => {
          const tx = (it, k, ph, type) => { const e = h('input', { type: type || 'text', placeholder: ph }); e.value = it[k]; e.oninput = () => { it[k] = e.value; }; return e; };
          box.replaceChildren(h('span', {}, f.label), ...items.map((it, i) => h('div', { style: 'border:1px solid var(--line);border-radius:12px;padding:10px;margin:8px 0' },
            h('b', {}, `বিজ্ঞাপন ${i + 1}`),
            tx(it, 'title', 'শিরোনাম (যেমন: আমাদের নতুন বই)'), tx(it, 'text', 'ছোট বিবরণ'), tx(it, 'imageUrl', 'ছবির লিংক (https://...jpg/png) — ফাঁকা রাখা যায়'),
            tx(it, 'link', 'ক্লিক করলে যে লিংকে যাবে (https://...)'), tx(it, 'button', 'বাটনের লেখা (যেমন: দেখুন)'),
            tx(it, 'slots', 'কোন স্লটে দেখাবে (all = সব স্লটে; নাহলে কমা দিয়ে স্লটের কী, যেমন: home_top,reader_top)'),
            tx(it, 'until', 'শেষ তারিখ (YYYY-MM-DD), ফাঁকা = সবসময়', 'text'),
            h('label', { class: 'chk' }, (() => { const c = h('input', { type: 'checkbox' }); c.checked = it.active; c.onchange = () => { it.active = c.checked; }; return c; })(), 'চালু'),
            h('div', { class: 'row' }, h('button', { class: 'btn bad sm', type: 'button', onclick: () => { items.splice(i, 1); draw(); } }, 'মুছুন')))),
            h('button', { class: 'btn gold sm', type: 'button', onclick: () => { items.push({ title: '', text: '', imageUrl: '', link: '', button: 'দেখুন', slots: 'all', until: '', active: true }); draw(); } }, '+ নতুন নিজস্ব বিজ্ঞাপন'));
        };
        draw();
        inputs[f.path] = { getHouse: () => items };
        return box;
      }
      if (f.type === 'select') {
        input = h('select', {}, ...f.options.map((o) => h('option', { value: o.value }, o.label)));
        input.value = v ?? f.default ?? f.options[0].value;
        inputs[f.path] = input;
        return h('label', { class: 'fld' }, h('span', {}, f.label), input, f.help ? h('small', {}, f.help) : null);
      }
      if (f.type === 'textarea') { input = h('textarea', { rows: f.rows || 3 }); input.value = f.json ? JSON.stringify(v ?? f.default ?? [], null, 1) : (v ?? f.default ?? ''); }
      else if (f.type === 'checks') {
        const sel = new Set(v ?? f.default ?? []);
        const boxes = f.options.map((o) => { const c = h('input', { type: 'checkbox', value: o.value }); c.checked = sel.has(o.value); return c; });
        inputs[f.path] = { boxes };
        return h('div', { class: 'fld' }, h('span', {}, f.label), ...boxes.map((c, i) => h('label', { class: 'chk' }, c, f.options[i].label)));
      } else { input = h('input', { type: f.type === 'number' ? 'number' : 'text' }); input.value = v ?? f.default ?? ''; }
      inputs[f.path] = input;
      return h('label', { class: 'fld' }, h('span', {}, f.label), input, f.help ? h('small', {}, f.help) : null);
    })));
  const save = h('button', { class: 'btn', onclick: () => guard(async () => {
    const data = {};
    for (const s of sections) for (const f of s.fields) {
      const el = inputs[f.path];
      let val;
      if (f.type === 'checkbox') val = el.checked;
      else if (f.type === 'checks') val = el.boxes.filter((c) => c.checked).map((c) => c.value);
      else if (f.type === 'houseads') val = el.getHouse().filter((x) => x.title.trim() || x.imageUrl.trim()).map((x) => ({ ...x, title: x.title.trim(), text: x.text.trim(), imageUrl: x.imageUrl.trim(), link: x.link.trim(), button: x.button.trim(), slots: (x.slots || 'all').trim() || 'all', until: x.until.trim() }));
      else if (f.type === 'tasbihlist') val = el.getTasbih().filter((x) => x.bn.trim()).map((x) => ({ id: x.id, ar: x.ar.trim(), bn: x.bn.trim(), meaning: x.meaning.trim(), target: Math.max(1, Math.floor(Number(x.target) || 33)), enabled: !!x.enabled }));
      else if (f.type === 'edulist') val = el.getEdu().filter((x) => x.level.trim() || x.degree.trim() || x.institute.trim()).map((x) => ({ level: x.level.trim(), degree: x.degree.trim(), institute: x.institute.trim(), period: x.period.trim() }));
      else if (f.type === 'lessons') val = el.getLessons().filter((x) => x.title.trim()).map((x) => ({ title: x.title.trim(), text: x.text.trim() }));
      else if (f.type === 'booklist') val = el.getBooks().map((b) => { const o = { ...b }; if (!o.hidden) delete o.hidden; return o; });
      else if (f.type === 'number') val = Number(el.value || 0);
      else if (f.json) { try { val = JSON.parse(el.value); } catch { throw new Error(`"${f.label}" সঠিক JSON নয়`); } }
      else val = el.value.trim();
      setPath(data, f.path, val);
    }
    await setDoc(doc(db, 'config', 'app'), data, { merge: true });
    toast('সংরক্ষিত — অ্যাপে সাথে সাথে কার্যকর হবে');
  }) }, 'সংরক্ষণ করুন');
  root.append(...cards, save);
}

// ---------- পেজ: ড্যাশবোর্ড ----------
async function dashboard(root) {
  root.replaceChildren(h('h2', {}, 'ড্যাশবোর্ড'), h('p', { class: 'desc' }, 'অ্যাপের ইউজার ও ব্যবহারের সারসংক্ষেপ'));
  const cnt = async (q) => (await getCountFromServer(q)).data().count;
  const ago = (d) => Timestamp.fromDate(new Date(Date.now() - d * 864e5));
  const users = collection(db, 'users');
  const [total, a1, a7, a30, new7, fb, nt] = await Promise.all([
    cnt(users), cnt(query(users, where('lastActive', '>=', ago(1)))), cnt(query(users, where('lastActive', '>=', ago(7)))),
    cnt(query(users, where('lastActive', '>=', ago(30)))), cnt(query(users, where('createdAt', '>=', ago(7)))),
    cnt(collection(db, 'feedback')), cnt(collection(db, 'notices')),
  ]);
  const stat = (v, l) => h('div', { class: 'stat' }, h('b', {}, n(v)), h('span', {}, l));
  root.append(h('div', { class: 'grid' }, stat(total, 'মোট ইউজার (ডাউনলোড/ইনস্টল)'), stat(a1, 'গত ২৪ ঘণ্টায় সক্রিয়'), stat(a7, 'গত ৭ দিনে সক্রিয়'),
    stat(a30, 'গত ৩০ দিনে সক্রিয়'), stat(new7, 'গত ৭ দিনে নতুন'), stat(fb, 'মতামত/বার্তা'), stat(nt, 'নোটিশ')));

  const days = await getDocs(query(collection(db, 'stats_daily'), orderBy(documentId(), 'desc'), limit(14)));
  const list = days.docs.map((d) => ({ id: d.id, ...d.data() })).reverse();
  const max = Math.max(1, ...list.map((d) => d.opens || 0));
  root.append(h('div', { class: 'card' }, h('b', {}, 'দৈনিক অ্যাপ খোলা (শেষ ১৪ দিন)'),
    h('div', { class: 'bar' }, ...list.map((d) => h('div', { style: `height:${Math.max(3, ((d.opens || 0) / max) * 100)}%` }, h('small', {}, d.opens || 0)))),
    h('div', { class: 'lab' }, ...list.map((d) => h('span', {}, d.id.slice(5))))));

  const feats = await getDocs(collection(db, 'features'));
  const titles = Object.fromEntries(feats.docs.map((d) => [d.id, d.data().title]));
  const tot = {};
  list.forEach((d) => Object.entries(d).forEach(([k, v]) => { if (k.startsWith('f_')) tot[k.slice(2)] = (tot[k.slice(2)] || 0) + v; }));
  const top = Object.entries(tot).sort((a, b) => b[1] - a[1]).slice(0, 12);
  const topMax = Math.max(1, ...top.map((t) => t[1]));
  root.append(h('div', { class: 'card' }, h('b', {}, 'জনপ্রিয় ফিচার (শেষ ১৪ দিন)'),
    top.length ? h('table', {}, ...top.map(([id, c]) => h('tr', {}, h('td', {}, titles[id] || id), h('td', { style: 'width:50%' }, h('div', { class: 'hbar' }, h('i', { style: `width:${(c / topMax) * 100}%` }))), h('td', {}, n(c)))))
      : h('p', { class: 'desc' }, 'এখনো ডেটা নেই।')));

  const us = await getDocs(query(users, orderBy('lastActive', 'desc'), limit(500)));
  const ver = {};
  us.docs.forEach((d) => { const v = d.data().version || '?'; ver[v] = (ver[v] || 0) + 1; });
  root.append(h('div', { class: 'card' }, h('b', {}, 'অ্যাপ ভার্সন (সর্বশেষ সক্রিয় ৫০০ ইউজার)'),
    h('table', {}, ...Object.entries(ver).sort((a, b) => b[1] - a[1]).map(([v, c]) => h('tr', {}, h('td', {}, v), h('td', {}, n(c)))))));
}

// ---------- পেজ: ফিচার ----------
const DEFAULT_FEATURES = [
  { id: 'quran', title: 'কুরআন', subtitle: 'বাংলা অর্থসহ', icon: 'menu_book', category: 'কুরআন', onHome: true, order: 1 },
  { id: 'ayatul_kursi', title: 'আয়াতুল কুরসি', subtitle: 'সূরা বাকারা ২:২৫৫', icon: 'shield', category: 'কুরআন', onHome: true, order: 2 },
  { id: 'qibla', title: 'কিবলা', subtitle: 'কম্পাস', icon: 'explore', category: 'নামাজ', onHome: true, order: 3 },
  { id: 'prayer_times', title: 'নামাজের সময়', subtitle: 'দৈনিক ও মাসিক', icon: 'time', category: 'নামাজ', onHome: true, order: 4 },
  { id: 'tasbih', title: 'তাসবীহ', subtitle: 'কাউন্টার', icon: 'touch_app', category: 'দোয়া ও আমল', onHome: true, order: 5 },
  { id: 'calendar', title: 'ক্যালেন্ডার', subtitle: 'হিজরি ও বাংলা', icon: 'calendar', category: 'বিশেষ দিন', onHome: true, order: 6 },
  { id: 'zakat', title: 'যাকাত হিসাব', subtitle: 'হিসাব করুন', icon: 'calculate', category: 'হিসাব-নিকাশ', onHome: true, order: 7 },
  { id: 'notices', title: 'নোটিশ', subtitle: 'নতুন ঘোষণা', icon: 'notifications', category: 'অন্যান্য', onHome: false, order: 8 },
  { id: 'duas', title: 'দোয়া সমূহ', subtitle: 'দৈনন্দিন দোয়া', icon: 'dua', category: 'দোয়া ও আমল', kind: 'list', onHome: false, order: 9 },
  { id: 'names99', title: 'আসমাউল হুসনা', subtitle: '৯৯ নাম', icon: 'star', category: 'দোয়া ও আমল', kind: 'list', onHome: false, order: 10 },
  { id: 'topics', title: 'বিষয়ভিত্তিক আয়াত', subtitle: 'বিষয় ধরে পড়ুন', icon: 'list', category: 'কুরআন', onHome: false, order: 11 },
  { id: 'hifz', title: 'হিফজ মোড', subtitle: 'মুখস্থ ও রিভিশন', icon: 'book', category: 'কুরআন', onHome: false, order: 12 },
  { id: 'khatm', title: 'খতম পরিকল্পনা', subtitle: 'দিনের ভাগ', icon: 'calendar', category: 'কুরআন', onHome: false, order: 13 },
  { id: 'words', title: 'কুরআনের অনুবাদ শিখি', subtitle: 'বেশি আসা ৩০০ শব্দ', icon: 'language', category: 'কুরআন', onHome: false, order: 14 },
  { id: 'surah_alarm', title: 'সুরা অ্যালার্ম', subtitle: 'সময়মতো তিলাওয়াত বাজবে', icon: 'time', category: 'কুরআন', onHome: false, order: 15 },
  { id: 'bookmarks', title: 'সংরক্ষিত আয়াত', subtitle: 'বুকমার্ক', icon: 'favorite', category: 'কুরআন', onHome: false, order: 16 },
  { id: 'namaz_shikkha', title: 'নামাজ শিক্ষা', subtitle: 'নামাজ শেখার পাঠ', icon: 'mosque', category: 'নামাজ', onHome: false, order: 17 },
  { id: 'tracker', title: 'নামাজ ট্র্যাকার', subtitle: 'ওয়াক্তের হিসাব', icon: 'list', category: 'নামাজ', onHome: false, order: 18 },
  { id: 'mosque', title: 'মসজিদ আশেপাশে', subtitle: 'ম্যাপে খুঁজুন', icon: 'mosque', category: 'নামাজ', onHome: false, order: 19 },
  { id: 'hadith', title: 'হাদিস গ্রন্থ', subtitle: 'বুখারী, মুসলিম ও আরও', icon: 'menu_book', category: 'হাদিস', onHome: false, order: 20 },
  { id: 'waaz', title: 'ওয়াজ ও গজল', subtitle: 'ভিডিও দেখুন-শুনুন', icon: 'article', category: 'হাদিস', onHome: false, order: 21 },
  { id: 'library', title: 'ইসলামিক বই', subtitle: 'বইয়ের সংগ্রহ', icon: 'book', category: 'হাদিস', onHome: false, order: 22 },
  { id: 'qa', title: 'প্রশ্নোত্তর', subtitle: 'জানুন ও জিজ্ঞাসা করুন', icon: 'info', category: 'হাদিস', onHome: false, order: 23 },
  { id: 'hajj', title: 'হজ্ব ট্র্যাকার', subtitle: 'ধাপে ধাপে হজ্ব ও ওমরাহ', icon: 'mosque', category: 'বিশেষ দিন', onHome: false, order: 24 },
  { id: 'mirath', title: 'মীরাস ক্যালকুলেটর', subtitle: 'উত্তরাধিকার হিসাব', icon: 'calculate', category: 'হিসাব-নিকাশ', onHome: false, order: 25 },
];
const ICONS = ['menu_book', 'explore', 'touch_app', 'mosque', 'calendar', 'calculate', 'star', 'favorite', 'book', 'language', 'info', 'link', 'article', 'notifications', 'shield', 'dua', 'water', 'moon', 'time', 'list'];

async function featuresPage(root) {
  root.replaceChildren(h('h2', {}, 'ফিচার নিয়ন্ত্রণ'), h('p', { class: 'desc' }, 'যেকোনো ফিচার চালু/বন্ধ, ক্রম পরিবর্তন, নতুন ফিচার (লেখা-পাতা, তালিকা, লিংক) যোগ বা মুছুন — সাথে সাথে অ্যাপে কার্যকর।'));
  const box = h('div', { class: 'card' });
  root.append(box);
  const fields = (isNew, kind) => [
    { key: 'title', label: 'নাম', required: true },
    { key: 'subtitle', label: 'ছোট বিবরণ' },
    { key: 'category', label: 'বিভাগ', default: 'অন্যান্য', list: ['কুরআন', 'নামাজ', 'দোয়া ও আমল', 'হিসাব-নিকাশ', 'বিশেষ দিন', 'অন্যান্য'] },
    { key: 'icon', label: 'আইকন', type: 'select', options: ICONS, default: 'star' },
    ...(isNew ? [{ key: 'kind', label: 'ধরন', type: 'select', default: 'page', options: [
      { value: 'page', label: 'লেখা-পাতা (একটি লেখা দেখাবে)' }, { value: 'list', label: 'তালিকা (দোয়া/নামের মতো অনেক আইটেম)' }, { value: 'link', label: 'লিংক (ব্রাউজারে খুলবে)' }] }] : []),
    { key: 'body', label: 'লেখা / লিংকের URL', type: 'textarea', rows: 6, help: 'লেখা-পাতার জন্য পুরো লেখা; লিংকের জন্য https://... ঠিকানা; তালিকার জন্য ফাঁকা রাখুন।' },
    { key: 'order', label: 'ক্রম (ছোট সংখ্যা আগে)', type: 'number', default: 50 },
    { key: 'onHome', label: 'হোম স্ক্রিনে দেখাবে', type: 'checkbox' },
    { key: 'enabled', label: 'চালু', type: 'checkbox', default: true },
  ];
  async function load() {
    box.replaceChildren('লোড হচ্ছে...');
    const snap = await getDocs(collection(db, 'features'));
    const rows = snap.docs.map((d) => ({ id: d.id, ...d.data() })).sort((a, b) => (a.order ?? 100) - (b.order ?? 100));
    const upd = (r, patch) => guard(async () => { await updateDoc(doc(db, 'features', r.id), patch); toast('হয়েছে'); });
    const head = h('div', { class: 'row sp' }, h('b', {}, `মোট ${n(rows.length)}টি ফিচার`), h('div', { class: 'row' },
      h('button', { class: 'btn ghost', onclick: seed }, 'ডিফল্ট ফিচার যোগ করুন'),
      h('button', { class: 'btn gold', onclick: addNew }, '+ নতুন ফিচার')));
    const table = h('table', {}, h('tr', {}, ...['চালু', 'নাম', 'বিভাগ', 'ধরন', 'হোমে', 'ক্রম', ''].map((t) => h('th', {}, t))),
      ...rows.map((r) => {
        const on = h('input', { type: 'checkbox', checked: r.enabled !== false, onchange: (e) => upd(r, { enabled: e.target.checked }) });
        const home = h('input', { type: 'checkbox', checked: !!r.onHome, onchange: (e) => upd(r, { onHome: e.target.checked }) });
        const ord = h('input', { class: 'in', type: 'number', style: 'width:70px', value: r.order ?? 100, onchange: (e) => upd(r, { order: Number(e.target.value) }) });
        return h('tr', {}, h('td', {}, on), h('td', {}, h('b', {}, r.title), h('br'), h('small', {}, r.id)), h('td', {}, r.category), h('td', {}, h('span', { class: 'tag' }, r.kind || 'builtin')),
          h('td', {}, home), h('td', {}, ord), h('td', { class: 'row' },
            h('button', { class: 'btn ghost sm', onclick: () => edit(r) }, 'সম্পাদনা'),
            r.kind === 'list' ? h('button', { class: 'btn gold sm', onclick: () => items(r) }, 'আইটেম') : null,
            h('button', { class: 'btn bad sm', onclick: () => del(r) }, 'মুছুন')));
      }));
    box.replaceChildren(head, rows.length ? h('div', { class: 'tbl' }, table) : h('div', { class: 'warn' }, 'এখনো কোনো ফিচার সংরক্ষিত নেই — অ্যাপ এখন বিল্ট-ইন ডিফল্ট দেখাচ্ছে। "ডিফল্ট ফিচার যোগ করুন" চেপে সবগুলো এখানে আনুন, তারপর নিয়ন্ত্রণ করুন।'));
  }
  async function seed() {
    await guard(async () => {
      const snap = await getDocs(collection(db, 'features'));
      const have = new Set(snap.docs.map((d) => d.id));
      let c = 0;
      for (const f of DEFAULT_FEATURES) if (!have.has(f.id)) { await setDoc(doc(db, 'features', f.id), { kind: 'builtin', enabled: true, ...f }); c++; }
      toast(`${n(c)}টি যোগ হয়েছে`); load();
    });
  }
  async function addNew() {
    const v = await openForm({ title: 'নতুন ফিচার', fields: fields(true) });
    if (!v) return;
    await guard(async () => {
      const id = (slug(v.title) || 'f') + '_' + Date.now().toString(36);
      await setDoc(doc(db, 'features', id), v); toast('যোগ হয়েছে'); load();
    });
  }
  async function edit(r) {
    const v = await openForm({ title: 'ফিচার সম্পাদনা', fields: fields(false), values: r });
    if (v) await guard(async () => { await updateDoc(doc(db, 'features', r.id), v); toast('সংরক্ষিত'); load(); });
  }
  async function del(r) {
    if (!confirm(`"${r.title}" মুছবেন? (বিল্ট-ইন ফিচার মুছলে অ্যাপ থেকে সরে যাবে; ফিরিয়ে আনতে "ডিফল্ট ফিচার যোগ করুন" চাপুন)`)) return;
    await guard(async () => { await deleteDoc(doc(db, 'features', r.id)); load(); });
  }
  function items(r) {
    const modalRoot = h('div');
    const bg = h('div', { class: 'modalbg' }, h('div', { class: 'modal', style: 'max-width:900px' },
      h('div', { class: 'row sp' }, h('h3', {}, `${r.title} — আইটেম`), h('button', { class: 'btn ghost', onclick: () => bg.remove() }, 'বন্ধ')), modalRoot));
    document.body.append(bg);
    collectionPage(modalRoot, {
      col: 'feature_items', title: '', where: ['featureId', '==', r.id], extraData: { featureId: r.id },
      sort: (a, b) => (a.order ?? 0) - (b.order ?? 0),
      newDefaults: { active: true, order: 0 },
      columns: [{ key: 'order', label: 'ক্রম' }, { key: 'title', label: 'শিরোনাম' }, { key: 'arabic', label: 'আরবি' }, { key: 'body', label: 'বিবরণ' }, { key: 'active', label: 'চালু', render: (x) => (x.active === false ? 'না' : 'হ্যাঁ') }],
      fields: [
        { key: 'title', label: 'শিরোনাম (বাংলা)', required: true }, { key: 'arabic', label: 'আরবি টেক্সট', type: 'textarea', rows: 3 },
        { key: 'subtitle', label: 'উচ্চারণ / সূত্র' }, { key: 'body', label: 'অর্থ / ব্যাখ্যা', type: 'textarea', rows: 5 },
        { key: 'order', label: 'ক্রম', type: 'number' }, { key: 'active', label: 'চালু', type: 'checkbox', default: true },
      ],
    });
  }
  await guard(load);
}

// ---------- পেজ: কনটেন্ট ----------
async function contentPage(root) {
  root.replaceChildren(h('h2', {}, 'কনটেন্ট'), h('p', { class: 'desc' }, 'আজকের হাদিস ও ইসলামিক বিশেষ দিন। (দোয়া/৯৯ নাম: "ফিচার" পেজে সংশ্লিষ্ট ফিচারের "আইটেম" বোতাম)'));
  const a = h('div'), b = h('div');
  root.append(h('h3', {}, 'হাদিস'), a, h('h3', {}, 'ইসলামিক বিশেষ দিন'), b);
  const months = ['১ মুহাররম', '২ সফর', '৩ রবিউল আউয়াল', '৪ রবিউস সানি', '৫ জমাদিউল আউয়াল', '৬ জমাদিউস সানি', '৭ রজব', "৮ শা'বান", '৯ রমজান', '১০ শাওয়াল', '১১ জিলকদ', '১২ জিলহজ'].map((m, i) => ({ value: i + 1, label: m }));
  await collectionPage(a, {
    col: 'hadiths', title: '', desc: 'প্রতিদিন একটি করে ঘুরে ঘুরে হোম স্ক্রিনে আসবে। সূত্র (বই, নম্বর) অবশ্যই যাচাই করে লিখুন।',
    columns: [{ key: 'text', label: 'হাদিস' }, { key: 'source', label: 'সূত্র' }, { key: 'active', label: 'চালু', render: (x) => (x.active === false ? 'না' : 'হ্যাঁ') }],
    newDefaults: { active: true },
    fields: [{ key: 'collection', label: 'গ্রন্থ (যেমন: সহীহ বুখারী) — ফিল্টারে দেখাবে' }, { key: 'arabic', label: 'আরবি টেক্সট (ঐচ্ছিক, নির্ভরযোগ্য উৎস থেকে)', type: 'textarea', rows: 3 }, { key: 'text', label: 'হাদিসের বাংলা', type: 'textarea', rows: 5, required: true }, { key: 'narrator', label: 'বর্ণনাকারী' }, { key: 'source', label: 'সূত্র (যেমন: সহীহ বুখারী, হাদিস নং)', required: true }, { key: 'grade', label: 'মান (সহীহ / হাসান / ... — যাচাই করে লিখুন)' }, { key: 'active', label: 'চালু (যাচাই শেষে)', type: 'checkbox', default: true }],
  });
  await collectionPage(b, {
    col: 'islamic_days', title: '', desc: 'হিজরি তারিখ ধরে প্রতি বছর নিজে থেকে হিসাব হয়ে অ্যাপের ক্যালেন্ডারে আসবে।',
    sort: (x, y) => (x.hijriMonth - y.hijriMonth) || (x.hijriDay - y.hijriDay),
    columns: [{ key: 'name', label: 'নাম' }, { key: 'hijriDay', label: 'হিজরি দিন' }, { key: 'hijriMonth', label: 'মাস (১-১২)' }, { key: 'note', label: 'নোট' }],
    newDefaults: { active: true, hijriDay: 1, hijriMonth: 1 },
    fields: [{ key: 'name', label: 'নাম', required: true }, { key: 'hijriMonth', label: 'হিজরি মাস', type: 'select', options: months, default: 1 }, { key: 'hijriDay', label: 'হিজরি তারিখ (১-৩০)', type: 'number' }, { key: 'note', label: 'সংক্ষিপ্ত নোট', type: 'textarea' }, { key: 'active', label: 'চালু', type: 'checkbox', default: true }],
  });
}

// ---------- পেজ: প্রশ্নোত্তর ----------
async function booksPage(root) {
  root.replaceChildren(h('h2', {}, 'ইসলামিক বই'), h('p', { class: 'desc' }, 'অ্যাপের আরও › ইসলামিক বই-এ যুক্ত বইগুলো দেখা যাবে। বইয়ের লিংকে (PDF বা ওয়েবসাইট) ক্লিক করলে ফোনের ব্রাউজারে খুলবে। শুধু সেই বই যুক্ত করুন, যেটা ছড়ানোর অনুমতি আছে বা যেটা উন্মুক্ত (পাবলিক ডোমেইন/লেখকের অনুমতিসহ)।'));
  const box = h('div');
  root.append(box);
  await collectionPage(box, {
    col: 'books', title: '',
    sort: (a, b) => (a.order ?? 0) - (b.order ?? 0),
    newDefaults: { active: false, order: 0 },
    columns: [{ key: 'order', label: 'ক্রম' }, { key: 'title', label: 'বই' }, { key: 'author', label: 'লেখক' }, { key: 'active', label: 'চালু', render: (x) => (x.active === false ? 'খসড়া' : 'চালু') }],
    fields: [
      { key: 'title', label: 'বইয়ের নাম', required: true },
      { key: 'author', label: 'লেখক' },
      { key: 'category', label: 'বিভাগ (যেমন: আকীদা, ফিকহ, সীরাত)' },
      { key: 'description', label: 'সংক্ষিপ্ত পরিচিতি', type: 'textarea', rows: 4 },
      { key: 'url', label: 'বইয়ের লিংক (PDF/ওয়েবসাইট)', required: true },
      { key: 'order', label: 'ক্রম', type: 'number' },
      { key: 'active', label: 'চালু (অ্যাপে দেখাবে)', type: 'checkbox', default: false },
    ],
  });
}

async function qaPage(root) {
  root.replaceChildren(h('h2', {}, 'প্রশ্নোত্তর'), h('p', { class: 'desc' }, 'অ্যাপের "প্রশ্নোত্তর" ট্যাবে শুধু এখানে যুক্ত করা প্রশ্ন-উত্তর দেখা যাবে। নতুন প্রশ্ন পেলে যেকোনো সময় এখানে যোগ করুন। উত্তর যাচাই করে, সূত্রসহ লিখুন; খসড়া রাখতে "চালু" টিক তুলে রাখুন।'));
  const box = h('div');
  root.append(box);
  await collectionPage(box, {
    col: 'qa', title: '',
    sort: (a, b) => (a.order ?? 0) - (b.order ?? 0),
    newDefaults: { active: false, order: 0 },
    columns: [{ key: 'order', label: 'ক্রম' }, { key: 'question', label: 'প্রশ্ন' }, { key: 'category', label: 'বিভাগ' }, { key: 'active', label: 'চালু', render: (x) => (x.active === false ? 'খসড়া' : 'চালু') }],
    fields: [
      { key: 'question', label: 'প্রশ্ন', type: 'textarea', rows: 3, required: true },
      { key: 'answer', label: 'উত্তর', type: 'textarea', rows: 8, required: true },
      { key: 'references', label: 'সূত্র (কুরআন/হাদিস/আলেমের নাম ইত্যাদি)', type: 'textarea', rows: 3 },
      { key: 'category', label: 'বিভাগ (যেমন: নামাজ, রোজা, যাকাত)' },
      { key: 'order', label: 'ক্রম', type: 'number' },
      { key: 'active', label: 'চালু (অ্যাপে দেখাবে)', type: 'checkbox', default: false },
    ],
  });
}

async function mediaPage(root) {
  root.replaceChildren(h('h2', {}, 'ওয়াজ ও গজল'), h('p', { class: 'desc' }, 'ইউটিউব ভিডিওর লিংক (watch / youtu.be / shorts) যোগ করুন — অ্যাপের "ওয়াজ ও গজল" সেকশনে অ্যাপের ভেতরেই চলবে। শুধু সেই ভিডিও যোগ করুন যেটা শেয়ার/এমবেড করার অনুমতি আছে (ইউটিউবে "Allow embedding" চালু)। যাচাই করে "চালু" টিক দিন।'));
  const box = h('div');
  root.append(box);
  await collectionPage(box, {
    col: 'media', title: '',
    sort: (a, b) => (a.order ?? 0) - (b.order ?? 0),
    newDefaults: { active: true, order: 0, category: 'ওয়াজ' },
    columns: [{ key: 'order', label: 'ক্রম' }, { key: 'title', label: 'শিরোনাম' }, { key: 'category', label: 'বিভাগ' }, { key: 'speaker', label: 'বক্তা/শিল্পী' }, { key: 'active', label: 'চালু', render: (x) => (x.active === false ? 'খসড়া' : 'চালু') }],
    fields: [
      { key: 'title', label: 'শিরোনাম', required: true },
      { key: 'url', label: 'ইউটিউব লিংক', required: true },
      { key: 'category', label: 'বিভাগ', type: 'select', options: ['ওয়াজ', 'গজল', 'তিলাওয়াত', 'অন্যান্য'], default: 'ওয়াজ' },
      { key: 'speaker', label: 'বক্তা / শিল্পীর নাম' },
      { key: 'order', label: 'ক্রম', type: 'number' },
      { key: 'active', label: 'চালু (অ্যাপে দেখাবে)', type: 'checkbox', default: true },
    ],
  });
}

// ---------- পেজ: নোটিফিকেশন ----------
async function noticesPage(root) {
  root.replaceChildren(h('h2', {}, 'নোটিশ ও নোটিফিকেশন'), h('p', { class: 'desc' }, 'নোটিশ অ্যাপের 🔔 তালিকায় যাবে। "পুশ" টিক দিলে সবার ফোনে নোটিফিকেশনও যাবে — প্রকাশের পর সাধারণত ৫–১৫ মিনিটের মধ্যে (GitHub স্বয়ংক্রিয়ভাবে পাঠায়)। তালিকায় "পুশ গেছে" দেখালে পাঠানো হয়ে গেছে।'));
  const form = h('div', { class: 'card' });
  const t = h('input', { class: 'in', type: 'text', placeholder: 'শিরোনাম' });
  const b = h('textarea', { class: 'in', rows: 4, placeholder: 'বিস্তারিত' });
  const p = h('input', { type: 'checkbox' });
  form.append(h('div', { class: 'fld' }, t), h('div', { class: 'fld' }, b), h('label', { class: 'chk' }, p, 'পুশ নোটিফিকেশনও পাঠান (সবাইকে)'),
    h('button', { class: 'btn', onclick: () => guard(async () => {
      if (!t.value.trim() || !b.value.trim()) return toast('শিরোনাম ও বিবরণ দিন', true);
      await addDoc(collection(db, 'notices'), { title: t.value.trim(), body: b.value.trim(), push: p.checked, createdAt: serverTimestamp() });
      t.value = ''; b.value = ''; toast('প্রকাশিত হয়েছে'); list();
    }) }, 'প্রকাশ করুন'));
  const hist = h('div', { class: 'card' });
  root.append(form, hist);
  async function list() {
    const snap = await getDocs(query(collection(db, 'notices'), orderBy('createdAt', 'desc'), limit(50)));
    hist.replaceChildren(h('b', {}, 'পূর্বের নোটিশ'), h('div', { class: 'tbl' }, h('table', {},
      ...snap.docs.map((d) => { const x = d.data(); return h('tr', {}, h('td', {}, h('b', {}, x.title), h('br'), x.body), h('td', {}, fmtDate(x.createdAt), x.push ? h('div', {}, h('span', { class: 'tag' }, x.pushedAt ? 'পুশ গেছে' : 'পুশ অপেক্ষমাণ')) : null),
        h('td', {}, h('button', { class: 'btn bad sm', onclick: () => guard(async () => { if (confirm('মুছবেন?')) { await deleteDoc(d.ref); list(); } }) }, 'মুছুন'))); }))));
  }
  await guard(list);
}

// ---------- পেজ: অ্যাড ----------
const ADTYPES = [{ value: 'off', label: 'বন্ধ (কিছু দেখাবে না)' }, { value: 'banner', label: 'ব্যানার (AdMob)' }, { value: 'rect', label: 'বড় বক্স ৩০০×২৫০ (AdMob)' }, { value: 'native', label: 'নেটিভ — ছোট (AdMob)' }, { value: 'native_large', label: 'নেটিভ — বড় (AdMob)' }, { value: 'house', label: 'নিজস্ব বিজ্ঞাপন (নিচে যোগ করা)' }];
const adsPage = (root) => configPage(root, {
  title: 'অ্যাড নিয়ন্ত্রণ', desc: 'অ্যাপের যেকোনো জায়গায় কী ধরনের অ্যাড আসবে — সবকিছু এখান থেকে ঠিক হয়। পরিবর্তন সংরক্ষণ করলে অ্যাপে সাথে সাথে কার্যকর হয়, নতুন অ্যাপ বানাতে হয় না। উপরের "অ্যাড চালু" বন্ধ করলে সব অ্যাড একসাথে বন্ধ।',
  sections: [
    { title: '১. মূল সুইচ', note: 'টেস্ট আইডি থাকলে টেস্ট অ্যাড আসে। প্লে স্টোরে প্রকাশের আগে নিচে আসল AdMob ইউনিট আইডি বসান। (AdMob অ্যাপ আইডি আলাদা — সেটি GitHub এর ADMOB_APP_ID সেটিংয়ে দিতে হয়।)', fields: [
      { path: 'ads.enabled', label: 'অ্যাড চালু (বন্ধ করলে সব ধরনের অ্যাড বন্ধ)', type: 'checkbox', default: false },
      { path: 'ads.houseFallback', label: 'AdMob অ্যাড না এলে নিজস্ব বিজ্ঞাপন দেখাও (আয় বাড়ে, জায়গা ফাঁকা থাকে না)', type: 'checkbox', default: true },
      { path: 'ads.label', label: 'অ্যাডের ওপরের লেবেল', default: 'বিজ্ঞাপন' },
    ] },
    { title: '২. AdMob ইউনিট আইডি', note: 'AdMob → Apps → Ad units থেকে প্রতিটি ধরনের আইডি এনে বসান।', fields: [
      { path: 'ads.bannerUnitId', label: 'ব্যানার / বড় বক্স ইউনিট আইডি', default: 'ca-app-pub-3940256099942544/6300978111' },
      { path: 'ads.nativeUnitId', label: 'নেটিভ অ্যাডভান্সড ইউনিট আইডি', default: 'ca-app-pub-3940256099942544/2247696110' },
      { path: 'ads.interstitialUnitId', label: 'ফুলস্ক্রিন (Interstitial) ইউনিট আইডি', default: 'ca-app-pub-3940256099942544/1033173712' },
      { path: 'ads.rewardedUnitId', label: 'রিওয়ার্ডেড ভিডিও ইউনিট আইডি', default: 'ca-app-pub-3940256099942544/5224354917' },
      { path: 'ads.appOpenUnitId', label: 'অ্যাপ-ওপেন ইউনিট আইডি', default: 'ca-app-pub-3940256099942544/9257395921' },
    ] },
    { title: '৩. কোথায় কী অ্যাড (স্লট)', note: 'প্রতিটি জায়গার জন্য ধরন বেছে নিন। "নিচে স্থির" জায়গাগুলোতে অ্যাড পর্দার নিচে আটকে থাকে; অন্যগুলো লেখার মাঝে ঢোকে। কম অ্যাড = ভালো অভিজ্ঞতা, তাই ২–৪টি জায়গা দিয়ে শুরু করুন।', fields: [
    { path: 'ads.slots.tab_home.type', label: 'হোম ট্যাব — নিচে স্থির', type: 'select', options: ADTYPES, default: 'banner' },
    { path: 'ads.slots.tab_quran.type', label: 'কুরআন ট্যাব — নিচে স্থির', type: 'select', options: ADTYPES, default: 'banner' },
    { path: 'ads.slots.tab_hadith.type', label: 'হাদিস ট্যাব — নিচে স্থির', type: 'select', options: ADTYPES, default: 'banner' },
    { path: 'ads.slots.tab_qa.type', label: 'প্রশ্নোত্তর ট্যাব — নিচে স্থির', type: 'select', options: ADTYPES, default: 'banner' },
    { path: 'ads.slots.tab_more.type', label: 'আরও ট্যাব — নিচে স্থির', type: 'select', options: ADTYPES, default: 'banner' },
    { path: 'ads.slots.home_top.type', label: 'হোম — উপরের দিকে (নামাজের কার্ডের পরে)', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.home_mid.type', label: 'হোম — মাঝে (শেষ পড়ার পরে)', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.home_bottom.type', label: 'হোম — একদম নিচে', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.reader_top.type', label: 'কুরআন পাঠ — সূরার শুরুতে', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.reader_bottom.type', label: 'কুরআন পাঠ — নিচে স্থির', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.hub_top.type', label: 'নামাজ শিক্ষা/দোয়া/৫ কালেমা ইত্যাদি শিক্ষা-পেজ — উপরে', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.hub_bottom.type', label: 'শিক্ষা-পেজ — নিচে স্থির', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.prayer_bottom.type', label: 'নামাজের সময় — নিচে স্থির', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.tasbih_bottom.type', label: 'তাসবীহ — নিচে স্থির', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.hajj_bottom.type', label: 'হজ্ব ট্র্যাকার — নিচে স্থির', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.zakat_bottom.type', label: 'যাকাত — নিচে স্থির', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.calendar_bottom.type', label: 'ক্যালেন্ডার — নিচে স্থির', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.quran_inline.type', label: 'কুরআন সূরার তালিকা — মাঝে মাঝে (ইনলাইন)', type: 'select', options: ADTYPES, default: 'off' },
    { path: 'ads.slots.quran_inline.every', label: '↳ প্রতি কয়টি সূরার পর একটি অ্যাড (খালি/০ হলে ৮)', type: 'number', default: 8 },
    ] },
    { title: '৪. ফুলস্ক্রিন অ্যাড (সূরা খোলার সময়)', fields: [
      { path: 'ads.interstitialEvery', label: 'প্রতি কয়বার সূরা খুললে একটি ফুলস্ক্রিন অ্যাড (০ = বন্ধ)', type: 'number', default: 0 },
      { path: 'ads.interstitialSkipFirst', label: 'প্রথম কয়বার সূরা খোলায় দেখাবে না (নতুন ইউজারকে বিরক্ত না করতে)', type: 'number', default: 2 },
      { path: 'ads.interstitialMinGapSec', label: 'দুই ফুলস্ক্রিন অ্যাডের মাঝে ন্যূনতম বিরতি (সেকেন্ড)', type: 'number', default: 120 },
    ] },
    { title: '৫. অ্যাপ-ওপেন অ্যাড', note: 'ইউজার অ্যাপ ছেড়ে ২০ সেকেন্ডের বেশি পরে ফিরলে দেখায়। (অ্যাপ প্রথম খোলার সময় বা অনুমতি-ডায়ালগের পর দেখায় না।)', fields: [
      { path: 'ads.appOpenEnabled', label: 'অ্যাপ-ওপেন অ্যাড চালু', type: 'checkbox', default: false },
      { path: 'ads.appOpenCooldownMin', label: 'দুইবারের মাঝে ন্যূনতম বিরতি (মিনিট)', type: 'number', default: 30 },
    ] },
    { title: '৬. "বিজ্ঞাপন সরান" (ভিডিও দেখে অ্যাডমুক্ত)', note: 'চালু থাকলে প্রতিটি অ্যাডের কোণে "বিজ্ঞাপন সরান" লিংক আসে। ইউজার একটি রিওয়ার্ডেড ভিডিও দেখলে নির্দিষ্ট সময় কোনো অ্যাড আসে না। এতে ইউজার খুশি থাকে, আপনারও আয় হয়।', fields: [
      { path: 'ads.rewardedEnabled', label: 'চালু', type: 'checkbox', default: true },
      { path: 'ads.adFreeMinutes', label: 'কত মিনিট অ্যাডমুক্ত থাকবে', type: 'number', default: 30 },
    ] },
    { title: '৭. নিজস্ব বিজ্ঞাপন', note: 'নিজের প্রচার (বই, অন্য অ্যাপ, মাদ্রাসা, স্পনসর ইত্যাদি) — ছবি, লেখা ও লিংকসহ। উপরের স্লটে ধরন "নিজস্ব বিজ্ঞাপন" বাছলে এগুলো ঘুরে ঘুরে দেখাবে; অথবা AdMob না এলে বিকল্প হিসেবে। অশ্লীল, ভুয়া বা বিভ্রান্তিকর বিজ্ঞাপন দেবেন না। ছবির লিংক এমন হতে হবে যা সরাসরি ছবি খোলে।', fields: [
      { path: 'ads.houseList', label: 'নিজস্ব বিজ্ঞাপনের তালিকা', type: 'houseads', default: [] },
    ] },
  ],
});

// ---------- পেজ: অ্যাপ কন্ট্রোল ----------
const controlPage = (root) => configPage(root, {
  title: 'অ্যাপ কন্ট্রোল', desc: 'অ্যাপের সাধারণ সেটিংস, ঘোষণা, আপডেট ও লিংক',
  sections: [
    { title: 'রক্ষণাবেক্ষণ মোড', note: 'চালু করলে সবার অ্যাপে শুধু বার্তা দেখাবে।', fields: [
      { path: 'maintenance.enabled', label: 'রক্ষণাবেক্ষণ মোড চালু', type: 'checkbox' },
      { path: 'maintenance.message', label: 'বার্তা', type: 'textarea', default: 'অ্যাপটি সাময়িকভাবে রক্ষণাবেক্ষণের কাজে আছে। একটু পরে আবার চেষ্টা করুন।' }] },
    { title: 'হিজরি তারিখ ও চাঁদ দেখা (রমজান, ঈদ)', note: 'প্রতিটি দেশের চাঁদ দেখার ঘোষণা অনুযায়ী অ্যাপের হিজরি তারিখ মেলাতে এখানে একবার বদলালেই ওই দেশের সব ব্যবহারকারীর (ফোনের লোকেশন থেকে দেশ চিনে) ক্যালেন্ডার, রমজানের সময়সূচী ও বিশেষ দিন ঠিক হয়ে যাবে। নিয়ম: অ্যাপে আজকের হিজরি তারিখ ঘোষিত তারিখের চেয়ে ১ দিন কম দেখালে সংখ্যা ১ বাড়ান, ১ দিন বেশি দেখালে ১ কমান। বন্ধ রাখলে ব্যবহারকারী সেটিংস থেকে নিজে ঠিক করতে পারবেন (ডিফল্ট −১)।', fields: [
      { path: 'hijriAdmin.enabled', label: 'সবার জন্য হিজরি সংশোধন চালু', type: 'checkbox', default: false },
      { path: 'hijriAdmin.countries', label: 'দেশ ধরে সংশোধন (প্রতি লাইনে একটি: দেশের কোড=সংখ্যা)', type: 'textarea', rows: 6, default: 'BD=-1', help: 'যেমন:\nBD=-1\nSA=0\nIN=-1\nPK=0\nকোড: BD বাংলাদেশ, SA সৌদি আরব, IN ভারত, PK পাকিস্তান, AE আমিরাত, MY মালয়েশিয়া, KW কুয়েত, QA কাতার, OM ওমান, SG সিঙ্গাপুর, GB যুক্তরাজ্য, US যুক্তরাষ্ট্র। তালিকায় না থাকা দেশের ব্যবহারকারী নিজের সেটিংস থেকে ঠিক করবে।' }] },
    { title: 'আপডেট বাধ্যতামূলক করা', note: 'ন্যূনতম বিল্ড নম্বরের চেয়ে পুরনো অ্যাপে "আপডেট করুন" পর্দা আসবে (প্লে স্টোরের version code)।', fields: [
      { path: 'minBuild', label: 'ন্যূনতম বিল্ড নম্বর (০ = বন্ধ)', type: 'number', default: 0 },
      { path: 'latestBuild', label: 'সর্বশেষ বিল্ড নম্বর (তথ্যের জন্য)', type: 'number', default: 0 },
      { path: 'updateUrl', label: 'প্লে স্টোর লিংক', help: 'https://play.google.com/store/apps/details?id=...' }] },
    { title: 'হোম স্ক্রিনের ঘোষণা ব্যানার', fields: [
      { path: 'announcement.enabled', label: 'ঘোষণা দেখান', type: 'checkbox' },
      { path: 'announcement.text', label: 'ঘোষণার লেখা', type: 'textarea' },
      { path: 'announcement.url', label: 'চাপলে যে লিংকে যাবে (ঐচ্ছিক)' }] },
    { title: 'জুম্আর কার্ড (শুক্রবারে)', fields: [
      { path: 'jummah.enabled', label: 'শুক্রবারে কার্ড দেখান', type: 'checkbox', default: true },
      { path: 'jummah.title', label: 'শিরোনাম', default: 'আজ পবিত্র জুম্আ' },
      { path: 'jummah.text', label: 'বার্তা', type: 'textarea', default: 'জুম্আর দিনের আমল ও দোয়া করতে ভুলবেন না।' }] },
    { title: 'লিংক ও শেয়ার', fields: [
      { path: 'links.playStore', label: 'প্লে স্টোরে অ্যাপের লিংক (থাকলে শেয়ারে এটাই যাবে)' }, { path: 'links.downloadUrl', label: 'বিকল্প ডাউনলোড লিংক (প্লে স্টোর লিংক খালি থাকলে শেয়ারে যাবে)' }, { path: 'links.moreApps', label: '"আরও অ্যাপ" লিংক' },
      { path: 'links.privacy', label: 'প্রাইভেসি পলিসির লিংক' }, { path: 'links.email', label: 'যোগাযোগের ইমেইল' },
      { path: 'shareText', label: 'শেয়ার করার বার্তা', type: 'textarea' }] },
    { title: 'ডেভেলপার সম্পর্কে পেজ', note: 'ছবি বদলাতে: ছবি imgbb.com এ আপলোড করে "Direct link" (i.ibb.co/... দিয়ে শুরু, শেষে .jpg/.png) এখানে বসান। ফাঁকা রাখলে নামের আদ্যক্ষর দেখাবে।', fields: [
      { path: 'developer.photo', label: 'প্রোফাইল ছবির লিংক (Direct link)' },
      { path: 'developer.name', label: 'নাম', default: 'Md. Abu Bakor Siddik' },
      { path: 'developer.address', label: 'ঠিকানা', default: 'Sherpur, Bogura, Bangladesh' },
      { path: 'developer.email', label: 'ইমেইল', default: 'quranhadith.abs@gmail.com' },
      { path: 'developer.whatsapp', label: 'WhatsApp লিংক', default: 'https://wa.me/mr.abubakorsiddik' },
      { path: 'developer.facebook', label: 'Facebook লিংক (ঐচ্ছিক)' },
      { path: 'developer.education', label: 'শিক্ষাগত যোগ্যতা (উপরে সবচেয়ে বড় ডিগ্রি রাখুন)', type: 'edulist', default: [] }] },
    { title: 'সূরা ফাতিহার আগে আউযুবিল্লাহ (অডিও)', fields: [
      { path: 'isteadhaAudio', label: 'আউযুবিল্লাহর অডিও (mp3) লিংক', help: 'এখানে সরাসরি .mp3 লিংক দিলে সূরা ফাতিহা শোনার শুরুতে এটি বাজবে। ফাঁকা থাকলে শুধু লেখা দেখাবে।' }] },
    { title: 'আজকের হাদিস', fields: [
      { path: 'hadithOverrideId', label: 'নির্দিষ্ট হাদিসের আইডি (ফাঁকা = প্রতিদিন ঘুরে ঘুরে)', help: 'কনটেন্ট পেজের হাদিস তালিকা থেকে ডকুমেন্ট আইডি কপি করতে হবে (Firebase Console এ দেখা যায়)।' }] },
    { title: 'শব্দার্থ (Word by word) সোর্স', note: 'Quran.com / Quran Foundation API ব্যবহার করা হয়। API-এর কী লাগলে এখানে দিন; কাজ না করলে অ্যাপ নিজে থেকে শব্দার্থ লুকিয়ে ফেলে।', fields: [
      { path: 'wbw.enabled', label: 'শব্দার্থ চালু', type: 'checkbox', default: true },
      { path: 'wbw.baseUrl', label: 'API ঠিকানা', default: 'https://api.quran.com/api/v4' },
      { path: 'wbw.clientId', label: 'Client ID (লাগলে)' }, { path: 'wbw.token', label: 'Access token (লাগলে)' }] },
    { title: 'বাংলা উচ্চারণ', note: 'যাচাই ও লাইসেন্স দেখার পর চালু করুন। URL এ সূরা নম্বরের জায়গায় {n} লিখুন। ডেটা না মিললে অ্যাপে অংশটি দেখাবে না।', fields: [
      { path: 'translit.enabled', label: 'উচ্চারণ চালু', type: 'checkbox', default: false },
      { path: 'translit.urlTemplate', label: 'URL (পুরো কুরআনের ফাইল, অথবা সূরাভিত্তিক হলে {n} = সূরা নম্বর)' }] },
    { title: 'হোমের শর্টকাট কার্ড', note: 'টিক দেওয়া কার্ডগুলোর প্রথম ৪টি হোমের উপরের সারিতে থাকবে, বাকিগুলো "সর্বশেষ পঠিত"-এর নিচে "প্রয়োজনীয়" অংশে (প্রতি সারিতে ৪টি)। টিক দিলে দেখাবে, টিক তুললে বাদ যাবে। ক্রম নিচের তালিকার ক্রমেই থাকবে। আলাদা নতুন পেজ/লিংক বানিয়ে "ফিচার" পেজে "হোমে দেখান" দিলেও এই সারিতে যোগ হবে।', fields: [
      { path: 'homeShortcuts', label: 'কার্ডসমূহ', type: 'checks', default: ['hadith', 'names99', 'duas', 'khatm', 'namaz_shikkha', 'library', 'ayatul_kursi', 'words', 'tracker', 'qibla', 'calendar', 'zakat'], options: [
        { value: 'hadith', label: 'হাদিস গ্রন্থ' }, { value: 'names99', label: 'আসমাউল হুসনা' }, { value: 'duas', label: 'দোয়া সমূহ' }, { value: 'khatm', label: 'খতম পরিকল্পনা' },
        { value: 'namaz_shikkha', label: 'নামাজ শিক্ষা' }, { value: 'library', label: 'ইসলামিক বই' }, { value: 'ayatul_kursi', label: 'আয়াতুল কুরসি' }, { value: 'words', label: 'কুরআনের অনুবাদ শিখি' },
        { value: 'tasbih', label: 'তাসবীহ' }, { value: 'tracker', label: 'নামাজ ট্র্যাকার' }, { value: 'topics', label: 'বিষয়ভিত্তিক আয়াত' }, { value: 'hifz', label: 'হিফজ মোড' },
        { value: 'bookmarks', label: 'সংরক্ষিত আয়াত' }, { value: 'mirath', label: 'মীরাস ক্যালকুলেটর' }, { value: 'qibla', label: 'কিবলা' }, { value: 'prayer_times', label: 'নামাজের সময়' },
        { value: 'calendar', label: 'ক্যালেন্ডার' }, { value: 'zakat', label: 'যাকাত হিসাব' }, { value: 'hajj', label: 'হজ্ব ট্র্যাকার' }, { value: 'waaz', label: 'ওয়াজ ও গজল' }, { value: 'surah_alarm', label: 'সুরা অ্যালার্ম' }] }] },
    { title: 'তাসবীহ', note: 'অ্যাপের "তাসবীহ" পেজের ডিফল্ট তালিকা। নতুন যোগ করুন, মুছুন, ক্রম বদলান, বা বন্ধ রেখে অ্যাপ থেকে লুকান। ব্যবহারকারীর নিজের যোগ করা তাসবীহ আলাদা থাকে, এতে প্রভাব পড়ে না। আরবি লেখা ও অর্থ নিজে যাচাই করে দিন। সংরক্ষণ বাটন চাপলে অ্যাপে কার্যকর হবে।', fields: [
      { path: 'tasbihList', label: 'তাসবীহ তালিকা', type: 'tasbihlist', default: [{ id: "subhanallah", ar: "سُبْحَانَ اللّٰهِ", bn: "সুবহানাল্লাহ", meaning: "আল্লাহ পবিত্র", target: 33, enabled: true }, { id: "alhamdulillah", ar: "الْحَمْدُ لِلّٰهِ", bn: "আলহামদুলিল্লাহ", meaning: "সকল প্রশংসা আল্লাহর", target: 33, enabled: true }, { id: "allahuakbar", ar: "اللّٰهُ أَكْبَرُ", bn: "আল্লাহু আকবার", meaning: "আল্লাহ সবচেয়ে বড়", target: 34, enabled: true }, { id: "la_ilaha", ar: "لَا إِلٰهَ إِلَّا اللّٰهُ", bn: "লা ইলাহা ইল্লাল্লাহ", meaning: "আল্লাহ ছাড়া কোনো ইলাহ নেই", target: 100, enabled: true }, { id: "istighfar", ar: "أَسْتَغْفِرُ اللّٰهَ", bn: "আস্তাগফিরুল্লাহ", meaning: "আমি আল্লাহর কাছে ক্ষমা চাই", target: 100, enabled: true }, { id: "durood", ar: "اللّٰهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ", bn: "দরুদ", meaning: "হে আল্লাহ, মুহাম্মাদ ﷺ-এর উপর রহমত বর্ষণ করুন", target: 100, enabled: true }, { id: "hawqala", ar: "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللّٰهِ", bn: "লা হাওলা ওয়ালা কুওওয়াতা", meaning: "আল্লাহর সাহায্য ছাড়া কোনো শক্তি ও ক্ষমতা নেই", target: 100, enabled: true }, { id: "subhan_bihamdihi", ar: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", bn: "সুবহানাল্লাহি ওয়া বিহামদিহী", meaning: "আল্লাহ পবিত্র এবং তাঁরই প্রশংসা", target: 100, enabled: true }, { id: "subhan_azim", ar: "سُبْحَانَ اللَّهِ الْعَظِيمِ وَبِحَمْدِهِ", bn: "সুবহানাল্লাহিল আযীম ওয়া বিহামদিহী", meaning: "মহান আল্লাহ পবিত্র এবং তাঁরই প্রশংসা", target: 100, enabled: true }, { id: "tahlil_full", ar: "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ", bn: "লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু", meaning: "আল্লাহ ছাড়া কোনো ইলাহ নেই, তিনি একক", target: 100, enabled: true }, { id: "kalima_tayyiba", ar: "لَا إِلَهَ إِلَّا اللَّهُ مُحَمَّدٌ رَسُولُ اللَّهِ", bn: "কালেমা তাইয়্যিবা", meaning: "আল্লাহ ছাড়া কোনো ইলাহ নেই, মুহাম্মাদ ﷺ আল্লাহর রাসূল", target: 100, enabled: true }, { id: "hasbunallah", ar: "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ", bn: "হাসবুনাল্লাহু ওয়া নি‘মাল ওয়াকীল", meaning: "আল্লাহই আমাদের জন্য যথেষ্ট, তিনি উত্তম কর্মবিধায়ক", target: 100, enabled: true }, { id: "tawba", ar: "رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ", bn: "রাব্বিগফিরলী ওয়া তুব ‘আলাইয়্যা", meaning: "হে প্রভু, আমাকে ক্ষমা করুন ও তওবা কবুল করুন", target: 100, enabled: true }, { id: "ya_hayyu", ar: "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ", bn: "ইয়া হাইয়ু ইয়া কাইয়ুমু", meaning: "হে চিরঞ্জীব, হে চিরস্থায়ী, আপনার রহমতের উসিলায় সাহায্য চাই", target: 100, enabled: true }, { id: "radhitu", ar: "رَضِيتُ بِاللَّهِ رَبًّا وَبِالْإِسْلَامِ دِينًا وَبِمُحَمَّدٍ نَبِيًّا", bn: "রাদীতু বিল্লাহি রাব্বা", meaning: "আল্লাহকে রব, ইসলামকে দ্বীন, মুহাম্মাদ ﷺ-কে নবী হিসেবে সন্তুষ্টচিত্তে মেনে নিলাম", target: 3, enabled: true }] }] },
    { title: 'নামাজ শিক্ষা', note: 'অ্যাপের "নামাজ শিক্ষা" পেজের পাঠ। শিরোনাম ও লেখা নিজে যাচাই করে দিন। কোনো পাঠ না থাকলে অ্যাপে "শীঘ্রই আসছে" দেখাবে।', fields: [
      { path: 'namazShikkha', label: 'পাঠসমূহ', type: 'lessons' }] },
    { title: 'হাদিস গ্রন্থ', note: 'প্রতিটি বইয়ের পাশের বাটনে চাপলে বইটি অ্যাপ থেকে লুকাবে বা আবার দেখাবে — তারপর নিচের সংরক্ষণ বাটন চাপুন। নতুন বই যোগ করতে হলে কোডে বইয়ের তথ্য (id, name, ben, ara, sections) যোগ করতে হয়; তার আগে লাইসেন্স ও অনুবাদ যাচাই করুন।', fields: [
      { path: 'hadithApi.baseUrl', label: 'ডেটা ঠিকানা (base URL)', default: 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1' },
      { path: 'hadithBooks', label: 'হাদিসের বই — লুকান / আবার রাখুন', type: 'booklist', default: [
        { id: 'bukhari', name: 'সহীহ বুখারী', ben: 'ben-bukhari', ara: 'ara-bukhari', sections: 97, arName: 'صحيح البخاري' }, { id: 'muslim', name: 'সহীহ মুসলিম', ben: 'ben-muslim', ara: 'ara-muslim', sections: 56, arName: 'صحيح مسلم' },
        { id: 'tirmidhi', name: 'জামে তিরমিজি', ben: 'ben-tirmidhi', ara: 'ara-tirmidhi', sections: 50, arName: 'جامع الترمذي' }, { id: 'abudawud', name: 'সুনান আবু দাউদ', ben: 'ben-abudawud', ara: 'ara-abudawud', sections: 43, arName: 'سنن أبي داود' },
        { id: 'nasai', name: 'সুনান নাসাই', ben: 'ben-nasai', ara: 'ara-nasai', sections: 51, arName: 'سنن النسائي' }, { id: 'ibnmajah', name: 'সুনান ইবনে মাজাহ', ben: 'ben-ibnmajah', ara: 'ara-ibnmajah', sections: 37, arName: 'سنن ابن ماجه' }] }] },
    { title: 'ক্বারী তালিকা', note: 'JSON: [{"id":"ar.alafasy","name":"নাম"}] — id অবশ্যই api.alquran.cloud এর অডিও এডিশন আইডি হতে হবে।', fields: [
      { path: 'reciters', label: 'ক্বারী (JSON)', type: 'textarea', rows: 10, json: true, default: [
        { id: 'ar.alafasy', name: 'মিশারী রাশিদ আল-আফাসী' }, { id: 'ar.abdulbasitmurattal', name: 'আব্দুল বাসিত আব্দুস সামাদ' }, { id: 'ar.abdurrahmaansudais', name: 'আব্দুর রহমান আস-সুদাইস' },
        { id: 'ar.saoodshuraym', name: 'সাউদ আশ-শুরাইম' }, { id: 'ar.husary', name: 'মাহমুদ খলিল আল-হুসারী' }, { id: 'ar.minshawi', name: 'মুহাম্মাদ সিদ্দিক আল-মিনশাবী' },
        { id: 'ar.hanirifai', name: 'হানি আর-রিফাই' }, { id: 'ar.shaatree', name: 'আবু বকর আশ-শাতেরী' }] }] },
  ],
});

// ---------- পেজ: মতামত ----------
const feedbackPage = (root) => collectionPage(root, {
  col: 'feedback', title: 'ইউজারদের মতামত', desc: 'অ্যাপ থেকে আসা বার্তা', canAdd: false,
  sort: (a, b) => (b.createdAt?.seconds || 0) - (a.createdAt?.seconds || 0),
  columns: [{ key: 'createdAt', label: 'কখন', render: (r) => fmtDate(r.createdAt) }, { key: 'message', label: 'বার্তা', render: (r) => r.message }, { key: 'version', label: 'ভার্সন' }],
});

// ---------- পেজ: এডমিন ----------
const adminsPage = async (root) => {
  await collectionPage(root, {
    col: 'admins', title: 'এডমিন ব্যবস্থাপনা', desc: `নতুন এডমিন যোগ করতে: তাকে Firebase Authentication এ ইউজার বানিয়ে তার UID এখানে দিন। আপনার UID: ${me.uid}`,
    columns: [{ key: 'id', label: 'UID' }, { key: 'email', label: 'ইমেইল / নাম' }],
    fields: [{ key: 'email', label: 'ইমেইল / নাম', required: true }],
    canAdd: false,
  });
  root.append(h('div', { class: 'card' }, h('button', { class: 'btn gold', onclick: () => guard(async () => {
    const v = await openForm({ title: 'নতুন এডমিন', fields: [{ key: 'uid', label: 'UID', required: true }, { key: 'email', label: 'ইমেইল / নাম', required: true }] });
    if (!v) return;
    await setDoc(doc(db, 'admins', v.uid), { email: v.email, addedAt: serverTimestamp() }); toast('যোগ হয়েছে'); route();
  }) }, '+ এডমিন যোগ করুন')));
};

// ---------- রাউটার ----------
const PAGES = [
  ['dashboard', 'ড্যাশবোর্ড', dashboard], ['features', 'ফিচার', featuresPage], ['content', 'কনটেন্ট', contentPage], ['qa', 'প্রশ্নোত্তর', qaPage], ['books', 'ইসলামিক বই', booksPage], ['media', 'ওয়াজ ও গজল', mediaPage], ['notices', 'নোটিশ/পুশ', noticesPage],
  ['ads', 'অ্যাড', adsPage], ['control', 'অ্যাপ কন্ট্রোল', controlPage], ['feedback', 'মতামত', feedbackPage], ['admins', 'এডমিন', adminsPage],
];
let mainEl;
function route() {
  const id = location.hash.slice(1) || 'dashboard';
  const page = PAGES.find((p) => p[0] === id) || PAGES[0];
  document.querySelectorAll('.side a').forEach((a) => a.classList.toggle('on', a.dataset.id === page[0]));
  mainEl.replaceChildren('লোড হচ্ছে...');
  guard(() => page[2](mainEl));
}
window.addEventListener('hashchange', () => me && route());

function shell() {
  mainEl = h('main');
  app.replaceChildren(h('div', { class: 'layout' },
    h('nav', { class: 'side' }, h('div', { class: 'brand' }, 'কুরআন - হাদিস'),
      ...PAGES.map(([id, label]) => h('a', { 'data-id': id, onclick: () => (location.hash = id) }, label)),
      h('button', { class: 'out', onclick: () => signOut(auth) }, 'লগ আউট')), mainEl));
  route();
}

function loginView(msg) {
  const e = h('input', { class: 'in', type: 'email', placeholder: 'ইমেইল', autocomplete: 'username' });
  const p = h('input', { class: 'in', type: 'password', placeholder: 'পাসওয়ার্ড', autocomplete: 'current-password' });
  const go = () => signInWithEmailAndPassword(auth, e.value.trim(), p.value).catch(() => toast('ইমেইল বা পাসওয়ার্ড ভুল', true));
  p.addEventListener('keydown', (ev) => ev.key === 'Enter' && go());
  app.replaceChildren(h('div', { class: 'center' }, h('div', { class: 'login' }, h('h1', {}, 'এডমিন প্যানেল'), h('p', { class: 'desc' }, 'কুরআন - হাদিস অ্যাপ নিয়ন্ত্রণ'),
    msg ? h('div', { class: 'warn' }, msg) : null,
    h('div', { class: 'fld' }, e), h('div', { class: 'fld' }, p), h('button', { class: 'btn', style: 'width:100%', onclick: go }, 'প্রবেশ করুন'))));
}

onAuthStateChanged(auth, async (u) => {
  me = null;
  if (!u) return loginView();
  const ok = await getDoc(doc(db, 'admins', u.uid)).then((s) => s.exists()).catch(() => false);
  if (!ok) {
    await signOut(auth);
    return loginView(`আপনি এডমিন নন। Firebase Console → Firestore → "admins" কালেকশনে Document ID = ${u.uid} দিয়ে একটি ডকুমেন্ট বানান (যেকোনো একটি ফিল্ড), তারপর আবার লগইন করুন।`);
  }
  me = u;
  shell();
});
