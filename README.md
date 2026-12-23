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
| Signing in on a cloud machine | **Doesn't work.** Details below |
| Opening a place, MCP tools, playtests in Studio | **Not tested**, because Studio opens nothing until it's signed in |
| Building a place file with Rojo and testing it with Lune | Works, no Studio or account needed |

### Why sign-in failed on a cloud machine

- **Quick Sign-in** needs the approving phone on the same network as Studio.
- **Emailed code** shows a "press and hold" human check, which is for a person to do.
- **Login via Browser** needs the browser on the same machine as Studio.

On a computer you sit at, you can do each of those yourself. Sign-in should work there, but it hasn't been tested. Studio should remember the account after that.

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
| Ubuntu's package servers, crates.io | Everything else |

## Run Studio

```sh
RS_DISPLAY=$DISPLAY /opt/rs/scripts/studio.sh   # on your own screen
/opt/rs/scripts/studio.sh                       # on a virtual screen
/opt/rs/scripts/screenshot.sh studio.png        # picture of the virtual screen
```

The scripts were tested as root. Run Studio as the same user that did the setup.

## Sign in from another device

Studio's **Login via Browser** can be finished in a browser on another device, as long as the final `roblox-studio-auth:` address gets back to the Studio that asked for it. Browsers hide that address when no Studio is installed next to them. The extension in `signin-extension/` shows it in a box with a **Copy** button.

**State: not proven yet.** The extension passed tests against stand-ins for the page. It hasn't run in a real browser, and no sign-in has been finished this way.

What it does: it runs only on `https://authorize.roblox.com`, waits for the server's answer that holds the address, and shows it. It stores and sends nothing. The code is about 60 lines in `signin-extension/show.js`, so read it before you install it.

1. Install `studio-signin-extension.zip` or `.xpi`. They're the same file, and it's **unsigned**:
   - **Firefox Nightly for Android** (not tested): set `xpinstall.signatures.required` to `false` in `about:config`. In Settings > About Firefox Nightly, tap the logo five times. Then use **Install extension from file** in Settings.
   - **Regular Firefox for Android** (not tested): it refuses unsigned extensions, so use `show-studio-signin-address.user.js` with the Violentmonkey add-on instead. Install Violentmonkey, then open the raw file in Firefox and confirm. A green strip on Roblox's page shows that it's running.
   - Chrome for Android has no extensions, and a `javascript:` bookmark showed nothing when tried there.
   - **Chrome on a computer** (not tested): unzip it, then use **Load unpacked** in `chrome://extensions` with Developer mode on.
2. Run `/opt/rs/scripts/start_login.sh`. It opens Studio, presses **Login via Browser** and prints the address to open on your device.
3. Sign in, tap **Continue** and copy the address from the box.
4. Run `/opt/rs/scripts/finish_login.sh`, paste the address and press Enter. Studio must still be running.
5. Remove the extension, or the script and Violentmonkey.

The address works like a one-time password. Give it only to your own Studio.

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
