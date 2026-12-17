#!/usr/bin/env bash
set -euo pipefail
umask 077
root=${STUDIO_ROOT:-/workspace/work/studio}
mkdir -p "$root"
cd "$root"
v=20261213220021
export PATH="$PWD/kombucha/kombucha-$v/bin:$PATH"
export WINEPREFIX="$PWD/prefix" XDG_CACHE_HOME="$PWD/cache"
export WINEDLLOVERRIDES='mscoree,mshtml=' WINEDEBUG=fixme-all
export LP_NUM_THREADS=2 QT_OPENGL=software LIBGL_ALWAYS_SOFTWARE=1
case ${1:-install} in
  studio) cd app-gl; exec wine RobloxStudioBeta.exe ;;
  mcp) cd app-gl; exec wine StudioMCP.exe ;;
  install) ;;
  *) exit 2 ;;
esac
mkdir -p kombucha packages
if [[ ! -x kombucha/kombucha-$v/bin/wine ]]; then
  sum=17d7c03d06a6d51d2bf4e51ec5116a28c78bb3d8d6130e413c8a181140763186
  if ! echo "$sum  wine.tar.xz" | sha256sum -c - 2>/dev/null; then
    curl -fsSL --retry 3 "https://github.com/vinegarhq/kombucha/releases/download/$v/kombucha-$v.tar.xz" -o wine.part
    echo "$sum  wine.part" | sha256sum -c -
    mv wine.part wine.tar.xz
  fi
  tar -xJf wine.tar.xz -C kombucha
fi
wine --version
if [[ ! -e app-gl ]]; then
python3 - <<'PY'
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import hashlib,json,shutil,subprocess,tempfile,zipfile

def fetch(url):
    return subprocess.check_output(["curl","-fsSL","--retry","3","--max-time","240",url])

v=json.loads(fetch("https://clientsettingscdn.roblox.com/v2/client-version/WindowsStudio64"))["clientVersionUpload"]
base="https://setup.rbxcdn.com/"+v+"-"
m=fetch(base+"rbxPkgManifest.txt").decode().split()
if m[0]!="v0" or (len(m)-1)%4:
    raise ValueError("Unexpected Studio manifest")
rows=list(zip(*[iter(m[1:])]*4))
dirs={}
def add(names,prefix="",folder=""):
    for n in names.split():
        dirs[prefix+n+".zip"]=folder+n
add("ApplicationConfig shaders BuiltInPlugins BuiltInStandalonePlugins Plugins StudioFonts ssl WebView2RuntimeInstaller")
add("avatar configs fonts sky sounds studio_svg_textures models qt_translations","content-","content/")
add("scripts translations models textures","extracontent-","ExtraContent/")
add("models textures","studiocontent-","StudioContent/")
for n in "redist RobloxStudio Libraries LibrariesQt5 WebView2".split():
    dirs[n+".zip"]=""
dirs.update({
    "content-textures2.zip":"content/textures",
    "content-textures3.zip":"PlatformContent/pc/textures",
    "content-terrain.zip":"PlatformContent/pc/terrain",
    "content-platform-fonts.zip":"PlatformContent/pc/fonts",
    "content-platform-dictionaries.zip":"PlatformContent/pc/shared_compression_dictionaries",
    "content-api-docs.zip":"content/api_docs",
    "extracontent-luapackages.zip":"ExtraContent/LuaPackages"
})
if set(dirs)!={r[0] for r in rows}:
    raise ValueError("Studio package layout changed")
def download(row):
    name,digest,size,_=row
    p=Path("packages")/name
    def valid(data):
        return len(data)==int(size) and hashlib.md5(data).hexdigest()==digest
    if p.exists() and valid(p.read_bytes()):
        return
    data=fetch(base+name)
    if not valid(data):
        raise ValueError(name)
    p.write_bytes(data)
with ThreadPoolExecutor(4) as pool:
    list(pool.map(download,rows))
app=Path(tempfile.mkdtemp(dir=".",prefix="studio-")).resolve()
for name,folder in dirs.items():
    with zipfile.ZipFile(Path("packages")/name) as z:
        for f in z.infolist():
            rel=f.filename.replace(chr(92),"/")
            if rel.endswith("/"):
                continue
            p=(app/folder/rel.lstrip("/")).resolve()
            if not p.is_relative_to(app):
                raise ValueError(rel)
            p.parent.mkdir(parents=True,exist_ok=True)
            with z.open(f) as src,p.open("wb") as dst:
                shutil.copyfileobj(src,dst)
(app/"AppSettings.xml").write_text("<Settings><ContentFolder>content</ContentFolder><BaseUrl>http://www.roblox.com</BaseUrl></Settings>")
(app/"ClientSettings").mkdir(exist_ok=True)
(app/"ClientSettings/ClientAppSettings.json").write_text('{"FFlagDebugGraphicsPreferOpenGL":true,"DFIntTaskSchedulerTargetFps":24}')
for exe in ("RobloxStudioBeta.exe","StudioMCP.exe"):
    if not (app/exe).stat().st_size:
        raise ValueError(exe)
app.rename("app-gl")
PY
fi
test -s app-gl/RobloxStudioBeta.exe
test -s app-gl/StudioMCP.exe
echo "Studio and MCP installed"
