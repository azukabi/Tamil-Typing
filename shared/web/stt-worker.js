// Tamil speech -> Tamil text: tinyasr (WebAssembly), one model, one live session at a time.
// Based on the worker in tinyasr's web demo (Apache-2.0, https://github.com/dkaraush/tinyasr).
"use strict";
const LANG = "ta", BEAM = 1;
let x, M = 0, S = 0;
const mem = () => new Uint8Array(x.memory.buffer);
function str(p) { if (!p) return null; const m = mem(); let e = p; while (m[e]) e++; return new TextDecoder().decode(m.slice(p, e)); }
function put(b) { const p = x.tinyasr_alloc(b.length); mem().set(b, p); return [p, b.length]; }
function free([p, n]) { x.tinyasr_dealloc(p, n); }
function withPcm(a, f) {
  const p = x.tinyasr_alloc(a.length * 4);
  new Float32Array(x.memory.buffer, p, a.length).set(a);
  try { return f(p); } finally { x.tinyasr_dealloc(p, a.length * 4); }
}
async function get(url) { const r = await fetch(url); if (!r.ok) throw new Error(url + ": " + r.status); return r.arrayBuffer(); }
async function gunzip(buf) {
  const b = new Uint8Array(buf, 0, 2);
  if (b[0] !== 0x1f || b[1] !== 0x8b) return new Uint8Array(buf);
  return new Uint8Array(await new Response(new Blob([buf]).stream().pipeThrough(new DecompressionStream("gzip"))).arrayBuffer());
}
async function init() {
  const env = { env: { now: () => performance.now() / 1000 } };
  let bin = await get("engine/tinyasr-relaxed.wasm");
  if (!WebAssembly.validate(bin)) bin = await get("engine/tinyasr.wasm");
  x = (await WebAssembly.instantiate(bin, env)).instance.exports;
  const [model, vad, para] = await Promise.all(["ta-te-kn-ml.tzf.gz", "silero_vad.onnx.gz", "tinypar.tpar.gz"].map(f => get("engine/" + f).then(gunzip)));
  const a = put(model), v = put(vad), err = x.tinyasr_alloc(256);
  M = x.tinyasr_load(a[0], a[1], v[0], v[1], err, 256);
  free(a); free(v);
  if (!M) throw new Error(str(err) || "could not load the Tamil model");
  const p = put(para); x.tinyasr_set_para(M, p[0], p[1], err, 256); free(p);
  x.tinyasr_dealloc(err, 256);
}
function create(make) {
  const l = put(new TextEncoder().encode(LANG + "\0")), err = x.tinyasr_alloc(512);
  mem()[err] = 0;
  const p = make(l[0], err, 512), e = str(err);
  free(l); x.tinyasr_dealloc(err, 512);
  if (!p) throw new Error(e || "could not start recognition");
  return p;
}
const events = (id, json) => postMessage({ type: "events", id, ev: JSON.parse(json) });
let sid = 0;
function stop() {
  if (!S) return;
  events(sid, str(x.tinyasr_session_finish(S)));
  x.tinyasr_session_free(S); S = 0;
  postMessage({ type: "done", id: sid });
}
const ready = init().then(() => postMessage({ type: "ready" }), e => postMessage({ type: "error", fatal: true, text: String(e && e.message || e) }));
let chain = ready;
onmessage = ev => { chain = chain.then(() => handle(ev.data)).catch(e => postMessage({ type: "error", id: ev.data.id, text: String(e && e.message || e) })); };
function handle(m) {
  if (!M) return;
  if (m.type === "start") {
    stop(); sid = m.id;
    S = create((l, err, n) => x.tinyasr_session_new(M, l, x.tinyasr_clock(), BEAM, 0, err, n));
  } else if (m.type === "audio") {
    if (S) events(sid, str(withPcm(m.x, p => x.tinyasr_session_push(S, p, m.x.length))));
  } else if (m.type === "stop") {
    stop();
  } else if (m.type === "file") {
    stop();
    const f = create((l, err, n) => x.tinyasr_file_new(M, l, BEAM, err, n));
    const drain = () => { for (let r; (r = x.tinyasr_file_next(f));) postMessage({ type: "events", id: m.id, ev: [{ type: "commit", words: JSON.parse(str(r)) }], progress: x.tinyasr_file_position(f) / (m.x.length / 16000) }); };
    for (let o = 0; o < m.x.length; o += 80000) { const c = m.x.subarray(o, o + 80000); withPcm(c, p => x.tinyasr_file_push(f, p, c.length)); drain(); }
    x.tinyasr_file_finish(f); drain(); x.tinyasr_file_free(f);
    postMessage({ type: "done", id: m.id });
  }
}
