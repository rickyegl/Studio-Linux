#!/usr/bin/env python3
"""Download Roblox Studio (Windows x64) from Roblox's own CDN, check MD5s, unpack.
usage: install_studio.py DEST [version-guid]"""
import sys, json, hashlib, subprocess, zipfile, pathlib, concurrent.futures as cf
CDN = "https://setup.rbxcdn.com/"
def get(url, out=None):
    cmd = ["curl", "-fsSL", "--retry", "4", url] + (["-o", str(out)] if out else [])
    return subprocess.run(cmd, check=True, capture_output=not out).stdout
DIRS = {
 "ApplicationConfig":"ApplicationConfig","BuiltInPlugins":"BuiltInPlugins","BuiltInStandalonePlugins":"BuiltInStandalonePlugins",
 "Plugins":"Plugins","StudioFonts":"StudioFonts","WebView2":"","WebView2RuntimeInstaller":"WebView2RuntimeInstaller",
 "RobloxStudio":"","Libraries":"","LibrariesQt5":"","redist":"","shaders":"shaders","ssl":"ssl",
 "content-textures2":"content/textures","content-api-docs":"content/api_docs",
 "content-textures3":"PlatformContent/pc/textures","content-terrain":"PlatformContent/pc/terrain",
 "content-platform-fonts":"PlatformContent/pc/fonts","content-platform-dictionaries":"PlatformContent/pc/shared_compression_dictionaries",
 "extracontent-luapackages":"ExtraContent/LuaPackages"}
def folder(name):
    b = name[:-4]
    if b in DIRS: return DIRS[b]
    for p, r in (("extracontent-","ExtraContent/"),("studiocontent-","StudioContent/"),("content-","content/")):
        if b.startswith(p): return r + b[len(p):]
    print("note: unknown package, unpacking at root:", name); return ""
dest = pathlib.Path(sys.argv[1])
if len(sys.argv) > 2: guid, ver = sys.argv[2], "?"
else:
    j = json.loads(get("https://clientsettingscdn.roblox.com/v2/client-version/WindowsStudio64")); guid, ver = j["clientVersionUpload"], j["version"]
build = dest / guid; dl = dest / ("dl-" + guid); build.mkdir(parents=True, exist_ok=True); dl.mkdir(exist_ok=True)
lines = [l.strip() for l in get(f"{CDN}{guid}-rbxPkgManifest.txt").decode().splitlines() if l.strip()]
assert lines[0] == "v0"
pk = [lines[i:i+4] for i in range(1, len(lines), 4)]
def one(p):
    n, md5 = p[0], p[1]; f = dl / n
    if not (f.exists() and hashlib.md5(f.read_bytes()).hexdigest() == md5): get(f"{CDN}{guid}-{n}", f)
    assert hashlib.md5(f.read_bytes()).hexdigest() == md5, "checksum mismatch " + n
    if n.endswith(".zip"):
        root = (build / folder(n)).resolve()
        with zipfile.ZipFile(f) as z:
            for i in z.infolist():
                rel = i.filename.replace("\\", "/")
                t = (root / rel.lstrip("/")).resolve(); assert t.is_relative_to(root)
                if rel.endswith("/"): t.mkdir(parents=True, exist_ok=True); continue
                t.parent.mkdir(parents=True, exist_ok=True); t.write_bytes(z.read(i))
    else: (build / n).write_bytes(f.read_bytes())
    return n
with cf.ThreadPoolExecutor(6) as ex:
    for n in ex.map(one, pk): print("ok", n)
(build / "AppSettings.xml").write_text('<?xml version="1.0" encoding="UTF-8"?>\r\n<Settings>\r\n\t<ContentFolder>content</ContentFolder>\r\n\t<BaseUrl>http://www.roblox.com</BaseUrl>\r\n</Settings>\r\n')
link = dest / "current"; link.unlink(missing_ok=True); link.symlink_to(guid)
print("Studio", ver, guid)
