// Tamil Typing for Linux: an Electron window around the shared offline page in the "web" folder.
const { app, BrowserWindow, Menu, nativeTheme, protocol, session } = require("electron");
const fs = require("node:fs/promises"), path = require("node:path");

const START = "tamil://app/index.html";
const ours = url => typeof url === "string" && url.startsWith("tamil://app");
const TYPES = { ".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8", ".wasm": "application/wasm", ".png": "image/png", ".woff2": "font/woff2" };
// many Linux systems have no Tamil font, so one comes along
const FONT = '@font-face{font-family:"Noto Sans Tamil";src:local("Noto Sans Tamil"),url("tamil://app/font/tamil.woff2") format("woff2");unicode-range:U+0964-0965,U+0B82-0BFA,U+200C-200D,U+20B9,U+25CC}';

protocol.registerSchemesAsPrivileged([{ scheme: "tamil", privileges: { standard: true, secure: true, supportFetchAPI: true, stream: true } }]);

async function serve(req) {
  const p = decodeURIComponent(new URL(req.url).pathname);
  const root = p.startsWith("/font/") ? __dirname : path.join(process.resourcesPath, "web");
  const file = path.join(root, path.normalize(p));
  if (!file.startsWith(root + path.sep)) return new Response(null, { status: 404 });
  try { return new Response(await fs.readFile(file), { headers: { "Content-Type": TYPES[path.extname(file)] || "application/octet-stream", "Cache-Control": "no-store" } }); }
  catch { return new Response(null, { status: 404 }); }
}

let win;
function open() {
  win = new BrowserWindow({
    width: 780, height: 820, minWidth: 380, minHeight: 460, title: "Tamil Typing", icon: path.join(__dirname, "icon.png"),
    backgroundColor: nativeTheme.shouldUseDarkColors ? "#121513" : "#f4f5f2",
    webPreferences: { sandbox: true, contextIsolation: true, nodeIntegration: false, spellcheck: false },
  });
  const w = win.webContents;
  w.setWindowOpenHandler(() => ({ action: "deny" }));
  w.on("will-navigate", (e, url) => { if (!ours(url)) e.preventDefault(); });
  w.on("dom-ready", () => w.insertCSS(FONT));
  w.on("render-process-gone", (_, d) => { if (d.reason !== "clean-exit" && !win.isDestroyed()) w.reload(); });
  win.loadURL(START);
}

if (!app.requestSingleInstanceLock()) app.quit();
else {
  app.on("second-instance", () => { if (win) { if (win.isMinimized()) win.restore(); win.focus(); } });
  app.on("window-all-closed", () => app.quit());
  app.whenReady().then(() => {
    Menu.setApplicationMenu(null);
    const s = session.defaultSession;
    protocol.handle("tamil", serve);
    // nothing may go to the internet; the page gets the microphone and "Copy", nothing else
    s.webRequest.onBeforeRequest({ urls: ["http://*/*", "https://*/*", "ws://*/*", "wss://*/*"] }, (_, done) => done({ cancel: true }));
    s.setPermissionRequestHandler((w, kind, done, d) => done(ours(d.requestingUrl || w.getURL()) && (kind === "clipboard-sanitized-write" || (kind === "media" && !(d.mediaTypes || []).includes("video")))));
    s.setPermissionCheckHandler((w, kind, origin, d) => ours(origin) && (kind === "clipboard-sanitized-write" || (kind === "media" && d.mediaType !== "video")));
    open();
  });
}
