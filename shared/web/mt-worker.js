// Tamil text -> English text: IndicTrans2 200M (int8) on ONNX Runtime Web. Greedy decoding with a key/value cache.
"use strict";
importScripts("ort/ort.wasm.min.js", "tokenizer.js");
const LAYERS = 18, SRC = 122706, TGT = 32296, START = 2, MAX_NEW = 200;
ort.env.wasm.wasmPaths = new URL("ort/", location.href).href;
ort.env.wasm.numThreads = self.crossOriginIsolated ? Math.max(1, Math.min(4, (navigator.hardwareConcurrency || 2) >> 1)) : 1;
let enc, dec, past, src, tgt;
async function bytes(f) { const r = await fetch("mt/" + f); if (!r.ok) throw new Error(f + ": " + r.status); return new Uint8Array(await r.arrayBuffer()); }
async function session(model, data, buf) {
  return ort.InferenceSession.create(await bytes(model), { executionProviders: ["wasm"], graphOptimizationLevel: "all", enableCpuMemArena: false,
    externalData: [{ path: data, data: buf }] });
}
async function init() {
  src = new Bpe(JSON.parse(new TextDecoder().decode(await bytes("tokenizer_src.json"))));
  const t = JSON.parse(new TextDecoder().decode(await bytes("tokenizer_tgt.json")));
  tgt = []; for (const [w, i] of Object.entries(t.model.vocab)) tgt[i] = w;
  enc = await session("encoder_model.onnx", "encoder_model.onnx.data", await bytes("encoder_model.onnx.data"));
  const shared = await bytes("decoder_shared.onnx.data");
  dec = await session("decoder_model.onnx", "decoder_shared.onnx.data", shared);
  past = await session("decoder_with_past_model.onnx", "decoder_shared.onnx.data", shared);
}
const i64 = a => new ort.Tensor("int64", BigInt64Array.from(a, BigInt), [1, a.length]);
function argmax(t) {
  const d = t.data, n = t.dims[2], o = d.length - n; let b = 0;
  for (let i = 1; i < n; i++) if (d[o + i] > d[o + b]) b = i;
  return b;
}
async function translate(text) {
  const ids = encodeTamil(src, /[.?!।]\s*$/.test(text) ? text : text + ".", SRC).slice(0, 254);
  if (ids[ids.length - 1] !== 2) ids.push(2);
  const mask = i64(ids.map(() => 1));
  const h = (await enc.run({ input_ids: i64(ids), attention_mask: mask })).last_hidden_state;
  let out = await dec.run({ input_ids: i64([START]), encoder_hidden_states: h, encoder_attention_mask: mask });
  const names = past.inputNames.filter(n => n.startsWith("past_key_values"));
  const res = [], max = Math.min(MAX_NEW, ids.length * 3 + 10);
  for (;;) {
    const id = argmax(out[dec.outputNames[0]] || out[past.outputNames[0]]);
    if (id === EOS || res.length >= max) break;
    res.push(id);
    const feed = { input_ids: i64([id]), encoder_attention_mask: mask };
    // both decoders list their outputs as logits, then (self key, self value, cross key, cross value) per layer
    const o = (out.__names || dec.outputNames).slice(1);
    for (let l = 0; l < LAYERS; l++) ["decoder.key", "decoder.value", "encoder.key", "encoder.value"].forEach((k, j) => { feed[`past_key_values.${l}.${k}`] = out[o[l * 4 + j]]; });
    for (const k of Object.keys(feed)) if (k.startsWith("past") && !names.includes(k)) delete feed[k];
    out = await past.run(feed); Object.defineProperty(out, "__names", { value: past.outputNames });
  }
  return tidyEnglish(res.map(i => i < TGT && i !== UNK ? tgt[i] : "").join(""));
}
let chain = init().then(() => postMessage({ type: "ready", threads: ort.env.wasm.numThreads }), e => { postMessage({ type: "error", fatal: true, text: String(e && e.message || e) }); });
onmessage = ev => {
  chain = chain.then(async () => {
    if (!past) return;
    const t = performance.now(), en = await translate(ev.data.text);
    postMessage({ type: "result", text: ev.data.text, en, ms: performance.now() - t });
  }).catch(e => postMessage({ type: "error", src: ev.data.text, text: String(e && e.message || e) }));
};
