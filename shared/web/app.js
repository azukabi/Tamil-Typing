"use strict";
const $ = id => document.getElementById(id);
const KEY = "tamil-translator-cards";
const cards = [];            // {id, words, open, ta, el, done}
const cache = new Map();     // Tamil sentence -> English
let nextId = 1, live = null, mic = null, sttReady = false, mtReady = false, busy = null;

// ---- status line
function status(t, bad) { $("status").textContent = t; $("status").classList.toggle("bad", !!bad); }
function idle() {
  if (live) return;
  status(!sttReady ? "Getting ready…" : !mtReady ? "Loading the translator… you can start speaking" : "Ready");
}

// ---- sentences: translated one at a time, so finished ones appear while you still speak
function sentences(t) {
  const out = [];
  for (const s of t.match(/[^.?!।\n]+(?:[.?!।]+(?=\s|$)|[.?!।](?=\S)|\n|$)/g) || []) {
    const w = s.trim().split(/\s+/).filter(Boolean);
    for (let i = 0; i < w.length; i += 40) out.push(w.slice(i, i + 40).join(" "));
  }
  return out.filter(s => /[\p{L}\p{N}]/u.test(s));
}
// The Tamil model rarely writes full stops, so a pause in the speech also ends a sentence (shown as a new line).
const PAUSE = 0.7;
function textOf(c) {
  if (c.ta !== null) return c.ta;
  const w = [...c.words, ...c.open]; let t = "";
  w.forEach((x, i) => { t += (i ? (x.start - w[i - 1].end >= PAUSE ? "\n" : " ") : "") + x.text; });
  t = t.replace(/ *\n\s*/g, "\n");
  return (t.match(/['"]/g) || []).length === 1 ? t.replace(/['"]/, "") : t; // a lone quote mark is noise
}

// ---- cards
function addCard(c) {
  const el = document.createElement("article"); el.className = "card";
  el.innerHTML = '<div class="ta" lang="ta" role="textbox" aria-label="Tamil text, editable"></div><div class="en" lang="en"></div><div class="acts" hidden><button data-a="copy">Copy English</button><button data-a="copyta">Copy Tamil</button><button data-a="del">Delete</button></div>';
  c.el = el; cards.push(c); $("list").append(el); $("empty").hidden = true;
  const ta = el.querySelector(".ta");
  ta.addEventListener("blur", () => { if (!c.done) return; const t = ta.innerText.trim(); if (t !== c.ta) { c.ta = t; draw(c); save(); pump(); } });
  ta.addEventListener("keydown", e => { if (e.key === "Enter" && !e.isComposing) { e.preventDefault(); ta.blur(); } });
  el.addEventListener("click", e => {
    const a = e.target.dataset && e.target.dataset.a; if (!a) return;
    if (a === "del") { remove(c); save(); }
    else copy(a === "copy" ? english(c) : c.ta, e.target);
  });
  return c;
}
function remove(c) { cards.splice(cards.indexOf(c), 1); c.el.remove(); $("empty").hidden = cards.length > 0; buttons(); }
function english(c) { return sentences(textOf(c)).map(s => cache.get(s) || "").join(" ").trim(); }
function draw(c) {
  const t = textOf(c), ta = c.el.querySelector(".ta"), en = c.el.querySelector(".en");
  if (document.activeElement !== ta) ta.textContent = t || (c.done ? "" : "…");
  const list = sentences(t); en.textContent = "";
  let missing = false;
  list.forEach((s, i) => {
    const sp = document.createElement("span"), got = cache.get(s);
    if (got === undefined) { missing = true; sp.className = "wait"; sp.textContent = (c.shown[i] || "…") + " "; }
    else { sp.textContent = got + " "; c.shown[i] = got; }
    en.append(sp);
  });
  c.shown.length = list.length;
  if (c.done) { ta.setAttribute("contenteditable", "true"); c.el.querySelector(".acts").hidden = false; }
  return !missing;
}
function toEnd() { const m = $("main"); m.scrollTop = m.scrollHeight; }
function buttons() {
  $("mic").disabled = !sttReady || (live && !mic);
  $("open").disabled = !sttReady || !!live;
  $("clear").disabled = !!live || !cards.length;
}
async function copy(t, b) {
  let ok = true;
  try { await navigator.clipboard.writeText(t); }
  catch { const a = document.createElement("textarea"); a.value = t; document.body.append(a); a.select(); ok = document.execCommand("copy"); a.remove(); }
  const was = b.dataset.label || (b.dataset.label = b.textContent); b.textContent = ok ? "Copied" : "Could not copy"; setTimeout(() => { b.textContent = was; }, 1400);
}
function save() {
  try { localStorage.setItem(KEY, JSON.stringify(cards.filter(c => c.done && c.ta).slice(-100).map(c => ({ ta: c.ta, en: sentences(c.ta).map(s => [s, cache.get(s)]) })))); } catch {}
}
function load() {
  let old = []; try { old = JSON.parse(localStorage.getItem(KEY)) || []; } catch {}
  for (const o of old) { for (const [s, e] of o.en) if (e != null) cache.set(s, e); draw(addCard({ id: nextId++, words: [], open: [], ta: o.ta, done: true, shown: [] })); }
  toEnd();
}

// ---- translation queue: finished sentences first; the one being spoken once it holds still for a moment
const failed = new Set();
let timer = 0;
function pump() {
  if (!mtReady || busy !== null) return;
  for (let k = cards.length - 1; k >= 0; k--) {
    const c = cards[k], list = sentences(textOf(c));
    for (let i = 0; i < list.length; i++) {
      const s = list[i];
      if (cache.has(s) || failed.has(s)) continue;
      const growing = !c.done && i === list.length - 1;
      const since = performance.now() - (c.changed || 0);
      if (growing && since < 450) { clearTimeout(timer); timer = setTimeout(pump, 460 - since); continue; }
      busy = s; mt.postMessage({ text: s }); return;
    }
  }
}
const mt = new Worker("mt-worker.js");
mt.onmessage = ev => {
  const m = ev.data;
  if (m.type === "ready") { mtReady = true; idle(); }
  else if (m.type === "result") { cache.set(m.text, m.en); busy = null; for (const c of cards) draw(c); if (!live || mic) toEndIfLast(); save(); }
  else { busy = null; if (m.src) failed.add(m.src); status((m.fatal ? "The translator could not start: " : "Could not translate: ") + m.text, true); }
  pump();
};
mt.onerror = e => status("The translator could not start: " + (e.message || "unknown error"), true);
function toEndIfLast() { const m = $("main"); if (m.scrollHeight - m.scrollTop - m.clientHeight < 160) toEnd(); }

// ---- recognition
const stt = new Worker("stt-worker.js");
stt.onerror = e => status("Speech recognition could not start: " + (e.message || "unknown error"), true);
stt.onmessage = ev => {
  const m = ev.data;
  if (m.type === "ready") { sttReady = true; idle(); buttons(); return; }
  if (m.type === "error") { status((m.fatal ? "Speech recognition could not start: " : "Recognition problem: ") + m.text, true); if (live) { closeMic(); finish(live, true); } return; }
  const c = cards.find(c => c.id === m.id); if (!c) return;
  if (m.type === "events") {
    const before = textOf(c);
    for (const e of m.ev) {
      if (e.type === "commit") { c.words.push(...e.words); c.open = []; }
      else if (e.type === "replace") { c.words = e.words; c.open = []; }
      else if (e.type === "partial") c.open = [...(e.open || []), ...(e.tail || [])];
    }
    if (m.progress) status(`Reading the recording… ${Math.min(100, Math.round(m.progress * 100))}%`);
    if (textOf(c) !== before) { c.changed = performance.now(); draw(c); toEndIfLast(); }
    pump();
  } else if (m.type === "done") finish(c);
};
function begin() { live = addCard({ id: nextId++, words: [], open: [], ta: null, done: false, shown: [] }); draw(live); toEnd(); buttons(); return live; }
function finish(c, keepStatus) {
  c.ta = textOf(c).trim(); c.done = true; live = null;
  if (!c.ta) { remove(c); if (!keepStatus) status("No Tamil speech heard. Move closer and try again."); }
  else { draw(c); toEnd(); if (!keepStatus) idle(); }
  save(); buttons(); pump();
}

// ---- microphone: resampled to 16 kHz in an AudioWorklet (from tinyasr's web demo)
const WORKLET = `class P extends AudioWorkletProcessor{constructor(){super();this.r=sampleRate/16000;this.t=0;this.p=0;this.q=0;this.o=[]}
process(i){const c=i[0][0];if(!c)return true;const r=this.r,n=c.length,x=new Float32Array(n);
for(let j=0;j<n;j++){const a=j>0?c[j-1]:this.p,b=c[j],d=j+1<n?c[j+1]:c[j];x[j]=r>=2?(a+b+d)/3:b}
let t=this.t;while(t<n-1){const k=Math.floor(t),f=t-k,a=k<0?this.q:x[k];this.o.push(a+(x[k+1]-a)*f);t+=r}
this.t=t-n;this.p=c[n-1];this.q=x[n-1];
if(this.o.length>=1600){const o=Float32Array.from(this.o);this.o=[];this.port.postMessage(o,[o.buffer])}return true}}
registerProcessor("p",P)`;
async function startMic() {
  if (!navigator.mediaDevices) throw new Error("This device's web view has no microphone support.");
  const ctx = new AudioContext(), m = { ctx };
  try {
    m.stream = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: false, noiseSuppression: false, autoGainControl: true } });
    const url = URL.createObjectURL(new Blob([WORKLET], { type: "text/javascript" }));
    await ctx.audioWorklet.addModule(url); URL.revokeObjectURL(url);
    const node = new AudioWorkletNode(ctx, "p"), c = begin();
    stt.postMessage({ type: "start", id: c.id });
    node.port.onmessage = ev => {
      if (mic !== m) return;
      let p = 0; for (const v of ev.data) p = Math.max(p, Math.abs(v));
      $("mic").style.setProperty("--lv", Math.min(1, p * 2).toFixed(2));
      stt.postMessage({ type: "audio", x: ev.data }, [ev.data.buffer]);
    };
    ctx.createMediaStreamSource(m.stream).connect(node);
    node.connect(ctx.destination); // silent output; some web views only run connected nodes
    if (ctx.state === "suspended") await ctx.resume();
    m.stream.getAudioTracks()[0].onended = () => { if (mic === m) stopMic(); };
    mic = m;
  } catch (e) { if (m.stream) m.stream.getTracks().forEach(t => t.stop()); ctx.close(); if (live) { remove(live); live = null; } throw e; }
}
function closeMic() {
  if (!mic) return;
  mic.stream.getTracks().forEach(t => t.stop()); mic.ctx.close(); mic = null;
  $("mic").classList.remove("on"); $("mic").lastElementChild.textContent = "Speak";
}
function stopMic() { closeMic(); status("Finishing…"); stt.postMessage({ type: "stop" }); buttons(); }
let starting = false;
$("mic").onclick = async () => {
  if (mic) return stopMic();
  if (starting || live) return;
  starting = true;
  try { await startMic(); $("mic").classList.add("on"); $("mic").lastElementChild.textContent = "Stop"; status("Listening… speak in Tamil"); }
  catch (e) { status(e.name === "NotAllowedError" ? "Microphone is blocked. Allow it for this app in your device settings." : e.name === "NotFoundError" ? "No microphone found." : "Microphone problem: " + e.message, true); }
  starting = false; buttons();
};

// ---- audio files (voice notes)
$("open").onclick = () => $("file").click();
$("file").onchange = async () => {
  const f = $("file").files[0]; $("file").value = ""; if (!f || live) return;
  const c = begin(); status("Opening the recording…");
  try {
    const d = await new OfflineAudioContext(1, 1, 16000).decodeAudioData(await f.arrayBuffer());
    const x = new Float32Array(d.length);
    for (let k = 0; k < d.numberOfChannels; k++) { const s = d.getChannelData(k); for (let i = 0; i < x.length; i++) x[i] += s[i] / d.numberOfChannels; }
    stt.postMessage({ type: "file", id: c.id, x }, [x.buffer]);
  } catch { remove(c); live = null; buttons(); status("This file could not be opened as audio.", true); }
};
$("clear").onclick = () => { if (confirm("Delete all saved translations?")) { while (cards.length) remove(cards[0]); save(); idle(); } };
addEventListener("keydown", e => { if (e.code === "Space" && (e.target === document.body)) { e.preventDefault(); if (!$("mic").disabled) $("mic").click(); } });
load(); buttons();
// Windows only: tells the small local file server (Windows/package/app.ps1) that the window is still open.
if (location.hostname === "localhost") setInterval(() => fetch("/ping").catch(() => {}), 20000);
