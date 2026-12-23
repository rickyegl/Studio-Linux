// Runs only on https://authorize.roblox.com. When Roblox's reply holds the final
// roblox-studio-auth: address, show it with a Copy button. Nothing is stored or sent.
(() => {
  const PREFIX = "roblox-studio-auth:";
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
    copy.onclick = async () => {
      text.select();
      try {
        await navigator.clipboard.writeText(address);
        copy.textContent = "Copied";
      } catch {
        copy.textContent = document.execCommand("copy") ? "Copied" : "Press and hold the text to copy it";
      }
    };
    box.append(title, text, copy);
    document.documentElement.append(box);
  }

  function check(data) {
    const address = data && data.location;
    if (typeof address === "string" && address.startsWith(PREFIX)) show(address);
  }

  const readJson = Response.prototype.json;
  Response.prototype.json = async function () {
    const data = await readJson.call(this);
    check(data);
    return data;
  };

  const send = XMLHttpRequest.prototype.send;
  XMLHttpRequest.prototype.send = function (...args) {
    this.addEventListener("load", () => {
      try {
        check(this.responseType === "json" ? this.response : JSON.parse(this.responseText));
      } catch {}
    });
    return send.apply(this, args);
  };
})();
