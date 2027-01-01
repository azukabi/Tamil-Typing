// IndicTrans2's source / target text handling: Tamil -> shared Devanagari space -> BPE ids, and ids -> English.
"use strict";
const UNK = 3, EOS = 2, TAM = 16, ENG = 4;
// The model reads every Indian script as Devanagari; the Unicode blocks run in parallel, so it is a fixed offset.
function toDevanagari(s) {
  let o = "";
  for (const ch of s) { const c = ch.codePointAt(0) - 0x0B80; o += c >= 0 && c <= 0x6F ? String.fromCharCode(0x0900 + c) : ch; }
  return o;
}
function normalizeTamil(s) {
  return s.normalize("NFKC")
    .replace(/[\u200B-\u200F\uFEFF\u2060\u00AD]/g, "")
    .replace(/[\u0BE6-\u0BEF]/g, c => String(c.charCodeAt(0) - 0x0BE6))
    .replace(/[“”„«»]/g, '"').replace(/[‘’‚`´]/g, "'").replace(/[–—]/g, "-").replace(/…/g, "...")
    // punctuation stands alone, except inside numbers (3.5, 10:30)
    .replace(/([!-\/:-@\[-`{-~।॥])/g, " $1 ").replace(/\s+/g, " ")
    .replace(/(\d) ([.,:\/\-]) (?=\d)/g, "$1$2").trim();
}
class Bpe {
  constructor(json) {
    this.vocab = new Map(Object.entries(json.model.vocab));
    this.rank = new Map();
    json.model.merges.forEach((m, i) => this.rank.set(Array.isArray(m) ? m[0] + " " + m[1] : m, i));
  }
  word(w) {
    const t = Array.from(w);
    for (;;) {
      let best = Infinity, at = -1;
      for (let i = 0; i + 1 < t.length; i++) { const r = this.rank.get(t[i] + " " + t[i + 1]); if (r !== undefined && r < best) { best = r; at = i; } }
      if (at < 0) return t;
      t.splice(at, 2, t[at] + t[at + 1]);
    }
  }
  encode(text, size) {
    const ids = [];
    for (const w of text.split(" ")) {
      if (!w) continue;
      for (const p of this.word("\u2581" + w)) {
        let id = this.vocab.get(p); if (id === undefined || id >= size) id = UNK;
        if (id !== UNK || ids[ids.length - 1] !== UNK) ids.push(id);
      }
    }
    return ids;
  }
}
function encodeTamil(bpe, text, size) { return [TAM, ENG, ...bpe.encode(toDevanagari(normalizeTamil(text)), size), EOS]; }
function tidyEnglish(s) {
  return s.replace(/\u2581/g, " ").replace(/\s+/g, " ").trim()
    .replace(/ ([.,!?;:%)\]}])/g, "$1").replace(/([(\[{$₹]) /g, "$1")
    .replace(/ ' ?(s|t|re|ve|ll|d|m)\b/gi, "'$1").replace(/ n't\b/g, "n't")
    .replace(/(\w) - (\w)/g, "$1-$2").replace(/" ([^"]*?) "/g, '"$1"');
}
if (typeof module !== "undefined") module.exports = { Bpe, encodeTamil, tidyEnglish, toDevanagari, normalizeTamil };
