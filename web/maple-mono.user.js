// ==UserScript==
// @name         @resource+IDB 远程woff2字体(gh‑proxy加速)
// @match        *://*/*
// @resource     MY_FONT https://v4.gh-proxy.org/https://github.com/FLT18355/FLT18355.github.io/blob/main/public/font-full.woff2
// @grant        GM_getResourceURL
// @run-at       document-idle
// ==/UserScript==
(function () {
  'use strict';
  const FONT_FAMILY = "font‑full";
  const DB_NAME = "fontCacheDB";
  const STORE = "fonts";
  const KEY = "font‑full‑woff2";

  function openDB() {
    return new Promise((resolve, reject) => {
      const req = indexedDB.open(DB_NAME, 1);
      req.onupgradeneeded = e => {
        const db = e.target.result;
        if (!db.objectStoreNames.contains(STORE)) {
          db.createObjectStore(STORE);
        }
      };
      req.onsuccess = () => resolve(req.result);
      req.onerror = () => reject(req.error);
    });
  }

  async function getFontBlobFromResource() {
    const url = GM_getResourceURL("MY_FONT");
    const res = await fetch(url);
    if (!res.ok) throw new Error(`fetch resource fail:${res.status}`);
    return res.blob();
  }

  async function getFontUrl() {
    const db = await openDB();
    const tx = db.transaction(STORE, "readwrite");
    const store = tx.objectStore(STORE);
    const cached = await new Promise(res => store.get(KEY).onsuccess = e => res(e.target.result));

    if (cached) {
      return URL.createObjectURL(cached);
    }
    // IDB无缓存，从@resource拉取并存入IndexedDB
    const blob = await getFontBlobFromResource();
    await new Promise(res => store.put(blob, KEY).onsuccess = () => res());
    return URL.createObjectURL(blob);
  }

  async function injectFont(root) {
    const fontUrl = await getFontUrl();
    const css = `
    @font-face {
      font-family: "${FONT_FAMILY}";
      src: url("${fontUrl}") format("woff2");
      font-display: swap;
    }
    body :not(pre):not(code):not(kbd):not(.icon):not(.material-icons) {
      font-family: "${FONT_FAMILY}", system-ui, sans-serif !important;
    }
    `;
    if (root.adoptedStyleSheets) {
      const sheet = new CSSStyleSheet();
      sheet.replaceSync(css);
      root.adoptedStyleSheets.push(sheet);
    } else {
      const s = document.createElement('style');
      s.textContent = css;
      root.appendChild(s);
    }
  }

  // 主入口，失败兜底直接使用GM资源，跳过IDB
  injectFont(document).catch(async err => {
    console.error("IDB字体注入异常，直接回退GM资源：", err);
    const fontUrl = GM_getResourceURL("MY_FONT");
    const css = `
    @font-face {
      font-family: "${FONT_FAMILY}";
      src: url("${fontUrl}") format("woff2");
      font-display: swap;
    }
    body :not(pre):not(code):not(kbd):not(.icon):not(.material-icons) {
      font-family: "${FONT_FAMILY}", system-ui, sans-serif !important;
    }
    `;
    const s = document.createElement('style');
    s.textContent = css;
    (document.head || document.documentElement).appendChild(s);
  });

  // 监听Shadow‑DOM新增节点，给web component也注入字体
  const obs = new MutationObserver(muts => {
    for (const m of muts) {
      for (const el of m.addedNodes) {
        if (el.shadowRoot) injectFont(el.shadowRoot).catch(console.error);
      }
    }
  });
  obs.observe(document.body, { childList: true, subtree: true });
})();