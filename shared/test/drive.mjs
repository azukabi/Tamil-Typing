// Drives the running app over its debugging port (only open because the Windows or Linux test asked for it).
import { writeFileSync } from "node:fs";
const sleep = ms => new Promise(r => setTimeout(r, ms));
let page;
for (let i = 0; i < 90 && !page; i++) { try { page = (await (await fetch("http://127.0.0.1:9222/json")).json()).find(t => t.type === "page" && /^(https:\/\/tamil\.example|tamil:\/\/app)\//.test(t.url)); } catch {} if (!page) await sleep(1000); }
if (!page) { console.error("window did not open"); process.exit(1); }
const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise((r, j) => { ws.onopen = r; ws.onerror = j; });
let n = 0; const wait = new Map(); ws.onmessage = e => { const m = JSON.parse(e.data); if (wait.has(m.id)) { wait.get(m.id)(m); wait.delete(m.id); } };
const send = (method, params = {}) => new Promise(r => { wait.set(++n, r); ws.send(JSON.stringify({ id: n, method, params })); });
const js = async x => (await send("Runtime.evaluate", { expression: x, awaitPromise: true, returnByValue: true, userGesture: true })).result?.result?.value;
const status = () => js("document.getElementById('status').textContent");
const mic = "document.getElementById('mic')";
for (let i = 0; i < 90 && await js(mic + ".disabled") !== false; i++) await sleep(1000);
console.log("start:", await status());
if (process.argv[2] === "open-only") { // no recording to play: only check that the app opens and loads its speech model
  for (let i = 0; i < 60 && await status() !== "Ready"; i++) await sleep(1000);
  const ok = await status() === "Ready"; console.log("end:", await status()); process.exit(ok ? 0 : 1);
}
await js(mic + ".click()"); await sleep(9000);
console.log("listening:", await status()); await js(mic + ".click()");
let text = ""; for (let i = 0; i < 40; i++) { await sleep(1000); if (await js("!live")) break; }
text = await js("[...document.querySelectorAll('.ta')].map(e => e.textContent).join('\\n')") || "";
console.log("end:", await status()); console.log("text:", text);
const shot = await send("Page.captureScreenshot", { format: "png" }); if (shot.result) writeFileSync("app-test.png", Buffer.from(shot.result.data, "base64"));
if (await status() !== "Ready") { console.error("did not finish"); process.exit(1); }
process.exit(new RegExp(process.env.EXPECT || "குழந்தை|விளையாடு|மழை").test(text) ? 0 : 1);
