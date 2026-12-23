// ==UserScript==
// @name        Show Studio sign-in address
// @namespace   studio-linux
// @version     1.0.0
// @description Shows the roblox-studio-auth: address at the end of a Studio browser sign-in. Sends nothing anywhere.
// @match       https://authorize.roblox.com/*
// @run-at      document-start
// @inject-into content
// @noframes
// @grant       none
// ==/UserScript==

// For Violentmonkey in Firefox. The page's own security policy blocks scripts added to the
// page, so this runs beside it and watches the page's replies through Firefox's bridge.
(() => {
  const PREFIX = "roblox-studio-auth:";
  const page = window.wrappedJSObject || window;
  const share = typeof exportFunction === "function" ? (f) => exportFunction(f, page) : (f) => f;
  let shown = "";

  function show(address) {
    if (shown === address) return;
    shown = address;
    const box = document.createElement("div");
    box.style.cssText = "position:fixed;inset:0;z-index:2147483647;background:#fff;color:#111;" +
      "padding:24px 16px;font:16px/1.4 sans-serif;overflow:auto";
    const title = document.createElement("p");
    title.textContent = "Studio sign-in address. It works like a one-time password, so share it only with the Studio you started.";
    const text = document.createElement("textarea");
    text.readOnly = true;
    text.value = address;
    text.style.cssText = "width:100%;height:40vh;box-sizing:border-box;font:14px monospace;color:#111;background:#eee";
    const copy = document.createElement("button");
    copy.textContent = "Copy address";
    copy.style.cssText = "display:block;width:100%;margin-top:16px;padding:16px;font-size:18px";
    copy.addEventListener("click", async () => {
      text.select();
      try {
        await navigator.clipboard.writeText(address);
        copy.textContent = "Copied";
      } catch {
        copy.textContent = document.execCommand("copy") ? "Copied" : "Press and hold the text to copy it";
      }
    });
    box.append(title, text, copy);
    document.documentElement.append(box);
  }

  // A small strip that proves the script is running, before any address exists.
  function ready() {
    const strip = document.createElement("div");
    strip.textContent = "Sign-in address helper is on";
    strip.style.cssText = "position:fixed;bottom:0;left:0;right:0;z-index:2147483646;background:#063;color:#fff;" +
      "padding:8px;text-align:center;font:14px sans-serif";
    document.documentElement.append(strip);
  }

  const check = share((data) => {
    const address = data && data.location;
    if (typeof address === "string" && address.startsWith(PREFIX)) show(address);
  });
  const ignore = share(() => {});

  const readJson = page.Response.prototype.json;
  page.Response.prototype.json = share(function () {
    const reply = readJson.call(this);
    reply.then(check, ignore); // registered first, so the box is up before the page moves on
    return reply;
  });

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", ready);
  else ready();
})();
