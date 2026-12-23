# Roblox Studio on Linux

Runs the official Windows build of Roblox Studio, and the MCP server that ships inside it, on Linux through stock Wine. It also has a way to build and test games with no Studio at all.

Roblox doesn't support Studio on Linux. Nothing here changes Studio's files or gets around its sign-in.

## What works

Tested on 23 December 2026: Ubuntu 24.04, 4 cores, 15 GB of memory, no graphics card.

| Part | State |
|---|---|
| Studio 0.751 opens under WineHQ 12.0-rc3 | Works, drawn in software |
| Studio's sign-in window (Microsoft WebView2) | Works |
| Studio's MCP server (`StudioMCP.exe`) | Starts and answers |
| Signing in with Studio's own windows (phone, code, browser) | **Doesn't work** on a cloud machine. Details below |
| Signing in by importing auth from a device | Writes the cookie into Studio's credential store; **not verified end to end** |
| Opening a place, MCP tools, playtests in Studio | **Not tested**, because a real sign-in hasn't been completed here |
| Building a place file with Rojo and testing it with Lune | Works, no Studio or account needed |

### Signing in

- **Quick Sign-in** needs the approving phone on the same network as Studio.
- **Emailed code** shows a "press and hold" human check, which is for a person to do.
- **Login via Browser** needs the browser on the same machine as Studio.

No sign-in has been completed with this setup yet. Sign in on the computer that runs Studio, where you can do each of those yourself. Studio should remember the account after that.

If this machine has no screen, phone or browser to do that with, you can instead copy the sign-in from a device where you are already signed in. See **Sign in from device app data** below.

## Sign in from device app data

This skips every sign-in window. You export the `.ROBLOSECURITY` cookie from a device where you're already signed in to Roblox, and write it straight into Studio's credential store in the Wine prefix. Studio reads it at startup and comes up already signed in, with nothing to approve.

```sh
printf %s 'THE_COOKIE' | studio/import_login.sh --userid 1234567    # or: --file cookie.txt
```

- Pass your numeric Roblox **user id** with `--userid`. You can also let the script read it from the cookie with `--lookup` (that makes one HTTPS request to roblox.com for your own account; leave it off to stay fully offline).
- The cookie is read from `--file` or standard input only, never the command line, so it won't show up in your shell history or the process list. It's written encrypted the way Wine stores credentials, and no copy is left on disk.
- Then start Studio as usual: `/opt/rs/scripts/studio.sh`.

### No shell on the machine? Paste it over a tunnel

If you can't run a command on the machine (so the line above isn't an option), the same script can take the cookie from a web page instead:

```sh
studio/import_login.sh --serve --userid 1234567
```

This opens a [Cloudflare Quick Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/do-more-with-tunnels/trycloudflare/) (no Cloudflare account) to a one-field page served only on `127.0.0.1`, and prints a one-time `https://<random>.trycloudflare.com/<long-random-token>` URL. Open it, paste the cookie (you can fill in the user id there too), and it's imported here the same way as above. The page accepts one successful paste, then the tunnel and server shut down. Needs `cloudflared` on the machine (`setup.sh studio` installs it; the script prints how to get it if it's missing).

Because that URL briefly accepts a live session credential over the public internet, keep the window short: run `--serve` only when you're ready to paste, use the full URL with its token, close it as soon as it says it's done, and revoke the cookie afterward (below). The URL isn't guessable, is served only over the tunnel's HTTPS, and takes exactly one paste, but treat it as sensitive all the same.

### Where to get the cookie, and keep it safe

The value is the `.ROBLOSECURITY` cookie for `roblox.com`. On a device where you're signed in:

- **From a browser:** sign in to `roblox.com`, open the browser's cookie view (DevTools → Application/Storage → Cookies → `https://www.roblox.com`), and copy the whole value of the `.ROBLOSECURITY` cookie. It starts with `_|WARNING:-DO-NOT-SHARE-THIS...`.
- **From Roblox Studio on Windows:** it's in the Windows Credential Manager under `https://www.roblox.com:RobloxStudioAuth.ROBLOSECURITY<userid>` (the same place this script writes it), and your user id is in `https://www.roblox.com:RobloxStudioAuthuserid`.

**That cookie is your whole session, so treat it like a password.** Anyone who has it can act as you without your password or 2-step code. Never paste it anywhere but into this script, and never commit it. When you're done with the cloud machine, revoke it: on `roblox.com`, change nothing else but go to **Settings → Security → Sign out of all other sessions** (or change your password), which invalidates the cookie everywhere.

## Set up

Needs x86_64 Ubuntu 24.04, root, about 10 GB of disk, and Rust for the second part.

```sh
sudo bash studio/setup.sh studio   # Wine, Studio, WebView2
sudo bash studio/setup.sh tools    # Rojo and Lune
```

Everything goes in `/opt/rs`. Studio was rebuilt from empty folders with this script and opened again; Wine was already on that machine. Studio, Wine and WebView2 come from their makers' own servers, and Studio and WebView2 are checked against published checksums.

If your network only allows listed sites, allow:

| Site | For |
|---|---|
| `*.roblox.com`, `roblox.com`, `*.rbxcdn.com` | Studio and Roblox |
| `dl.winehq.org` | Wine |
| `msedge.api.cdp.microsoft.com`, `*.dl.delivery.mp.microsoft.com` | WebView2, for the sign-in window |
| `*.px-cloud.net`, `*.px-cdn.net`, `*.pxchk.net`, `*.px-client.net` | Roblox's human check |
| `github.com`, `*.githubusercontent.com`, `*.trycloudflare.com`, `*.argotunnel.com` | `cloudflared`, only for `import_login.sh --serve` |
| Ubuntu's package servers, crates.io | Everything else |

## Run Studio

```sh
RS_DISPLAY=$DISPLAY /opt/rs/scripts/studio.sh   # on your own screen
/opt/rs/scripts/studio.sh                       # on a virtual screen
/opt/rs/scripts/screenshot.sh studio.png        # picture of the virtual screen
```

The scripts were tested as root. Run Studio as the same user that did the setup.

## Browser sign-in helpers

These help you follow Studio's **Login via Browser** on the computer that runs Studio. No sign-in has been completed with them yet.

- `studio/start_login.sh` opens Studio, presses **Login via Browser** and prints the address to open.
- `studio/finish_login.sh` reads the final `roblox-studio-auth:` address and hands it to that same Studio.
- `show-studio-signin-address.user.js` shows the final address, which browsers normally hide. It showed the address in regular Firefox for Android with the Violentmonkey add-on.
- `signin-extension/`, also packed as `studio-signin-extension.zip` and `.xpi`, does the same as an unsigned extension. It passed tests against stand-ins for the page and hasn't run in a real browser.

The script and the extension run only on `https://authorize.roblox.com` and store and send nothing. The final address works like a one-time password, so give it only to your own Studio, and remove the script or extension afterwards.

## Connect the MCP

1. Sign in to Studio and open a place.
2. In Assistant, open **Manage MCP Servers** and turn on **Enable Studio as MCP server**.
3. Point your client at `/opt/rs/scripts/mcp-stdio.sh`. `.mcp.json` does that for Claude Code.

To call it from a shell:

```sh
python3 /opt/rs/scripts/mcp.py serve &
python3 /opt/rs/scripts/mcp.py call list_roblox_studios
python3 /opt/rs/scripts/mcp.py tools   # waits until a signed-in Studio connects
```

The MCP server only accepts a Studio from the same Wine folder, so always start both with these scripts.

## Build and test without Studio

`game/` is Coin Rush, a small coin-collecting game: 60-second rounds, first to 15 coins wins.

```sh
bash game/check.sh
```

That builds `game/build/CoinRush.rbxl` and runs the tests: the round rules, bots that play whole rounds against those rules, a check that every script compiles, and a check of what's inside the built file. It doesn't run Roblox's engine, so physics, looks, touch, sound and networking still need a playtest in Studio. The game hasn't had one yet.

## Things that cost time

- Studio skips software Vulkan ("Device llvmpipe is emulated, skipping"). Direct3D 11 through Wine works.
- WebView2 froze with `--disable-gpu` and crashed with no flag. `--use-angle=swiftshader --enable-unsafe-swiftshader` fixed it.
- Microsoft's WebView2 service uses a root certificate that Linux doesn't ship. `microsoft-root-2011.pem` is that public certificate, used for that one request.
- WebView2 ignores proxy variables, so `env.sh` passes `HTTPS_PROXY` to it.

## Credits

[Brine](https://github.com/EggyEgged/brine), [Vinegar](https://github.com/vinegarhq/vinegar) and [roblox-harness](https://github.com/rnguyen513/roblox-harness) showed how Studio's packages, WebView2 and MCP server behave under Wine. The table in `install_studio.py` that says which folder each Studio package goes in follows Brine's (MIT, © 2026 Brine contributors); the rest is written for this repository.
