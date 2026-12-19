"""Build the Community ZIPs and focused upgrades from this checkout. Python 3.10+."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo
import re
import wave

ROOT = Path(__file__).resolve().parent
OUT = ROOT / 'dist'
VERSIONS = ('3.7.0-HF4', '1.02')
SOLIS, GLOW = VERSIONS
BOTH = f'Solis-AfterGlow-V12-{SOLIS}-{GLOW}-Signature-HF1.zip'
DASH = f'Solis-V12-v{SOLIS}-Community-Signature-HF1.zip'
GAME = f'AfterGlow-Simulator-V12-v{GLOW}-Community-Guide-{SOLIS}.zip'
BOOT = 'Solis-Signature-V12-IMAGES-HF1.zip'
PATCH = f'Solis3-v{SOLIS}-From-HF2.zip'
MODEL = f'Solis3-v{SOLIS}-DefaultTheme.zip'
S = 'COPY/WIDGETS/Solis3'
G = 'COPY/WIDGETS/GlowFly'

def files(subdir):
    return {p.relative_to(ROOT).as_posix() for p in (ROOT/subdir).rglob('*')
            if p.is_file() and not any(x.startswith('.') for x in p.relative_to(ROOT).parts)
            and '__pycache__' not in p.parts and p.suffix not in ('.luac','.log','.pyc')}

def require(ok, msg):
    if not ok:
        raise ValueError(msg)

def signature():
    data = {}
    for name in ('splash.png', 'shutdown.png'):
        image = (ROOT / 'COPY/IMAGES' / name).read_bytes()
        # Native V12 display, opaque 8-bit RGB, non-interlaced.
        require(image[:29] == bytes.fromhex(
            '89504e470d0a1a0a 0000000d 49484452 00000140 000000f0 0802000000'
        ), 'unexpected Signature format: ' + name)
        data[name] = image
    require(data['splash.png'] != data['shutdown.png'], 'duplicate Signature images')
    return data

def validate():
    expected = {f'{G}/{n}.lua' for n in 'main city course draw impact lights motor physics'.split()}
    require(files(G) == expected, 'unexpected GlowFly file')
    source = (ROOT/G/'main.lua').read_text(encoding='utf-8')
    require('Community' in source and GLOW in source, 'wrong build')
    keys = re.findall(r'\{"([A-Za-z]+)",SWITCH,(-?\d+)\}',source)
    require(len(keys)==9 and all(value=='0' for _,value in keys), 'nonempty switch assignment')
    require(SOLIS.replace('-',' ') in (ROOT/S/'main.lua').read_text(encoding='utf-8')[:200], 'Solis version')
    expected = {f'{S}/{n}' for n in ('main.lua','nav.lua','rgb.lua','LICENSE.txt')}
    for name,zero,w,h in [('c','coast',392,86),('s','scope',320,96),('n','night',180,136),
                          ('rest','rest0',320,240),('nav','nav0',198,164),('rep','rep0',320,240)]:
        for i in (0,1,2,3,5,6):
            p = f'{S}/{name+str(i) if i else zero}.png'
            expected.add(p)
            buf = (ROOT/p).read_bytes()
            require(buf.startswith(b'\x89PNG\r\n\x1a\n') and buf[16:24]==w.to_bytes(4,'big')+h.to_bytes(4,'big'),p)
    require(files(S)==expected,'incomplete theme set')
    for name in files('COPY/SOUNDS'):
        with wave.open(str(ROOT/name),'rb') as w:
            require(w.getnframes()>0 and w.getparams()[:3]==(1,2,32000),name)
    require(len(files('COPY/SOUNDS'))==15 and len(files('COPY/THEMES'))==36,'sound or theme pack incomplete')
    require(len(files('COPY'))==101 and files('COPY/IMAGES')=={'COPY/IMAGES/splash.png','COPY/IMAGES/shutdown.png'},'unexpected SD layout')
    require(all(not n.startswith(('COPY/SCRIPTS/','COPY/MODELS/','COPY/RADIO/')) for n in files('COPY')),'unexpected model or script')

def build(name,paths,guide):
    data={n:(ROOT/n).read_bytes() for n in sorted(paths)}
    data['README.md']=guide.encode('utf-8')
    return archive(name, data)

def archive(name, data):
    require(len({n.lower() for n in data})==len(data),'case-insensitive collision')
    with ZipFile(OUT/name,'w',ZIP_DEFLATED) as z:
        for path,body in sorted(data.items()):
            stamp = (2026,12,18,21,35,0) if path in ('main.lua', S+'/main.lua') else (2026,12,18,0,0,0)
            info=ZipInfo(path,stamp)
            info.compress_type=ZIP_DEFLATED
            info.create_system=0
            info.external_attr=32
            z.writestr(info,body)
    with ZipFile(OUT/name) as z:
        require(z.testzip() is None and {n:z.read(n) for n in z.namelist()}==data,name)
    digest=sha256((OUT/name).read_bytes()).hexdigest()
    print(name,len(data),'files',len([n for n in data if n.startswith('COPY/')]),'SD files')
    return digest+'  '+name+'\n'

def main():
    validate()
    artwork = signature()
    OUT.mkdir(exist_ok=True)
    common={'LICENSE','Solis-AfterGlow-Quickstart.pdf','CHECKS.txt'}|files('Licenses')
    dash=(files('COPY')-files(G))|{'SOLIS.md','SOLIS.zh-TW.md'}|files('tests/solis')
    game=files(G)|files('AfterGlow')
    gallery=files('Preview/v37')
    dash|={n for n in gallery if not Path(n).name.startswith('arcade')}
    game|={n for n in gallery if Path(n).name.startswith('arcade')}
    system=common|dash|game|{'Preview/Pairs.wav','Preview/ModelTones.wav','START-HERE.txt'}
    url='https://github.com/ViVtor666/Solis-V12'
    def intro(title,links,steps):
        return ('# '+title+'\n\n'+links+' · [Quick start / 中英安裝](Solis-AfterGlow-Quickstart.pdf)\n\n'
        'Open `COPY` and merge the individual product folders on your SD card. Back up first. Keep your existing models and scripts.\n\n'
        '先備份，只合併 `COPY` 裡對應的資料夾，保留原本模型和腳本。\n\n'+steps+
        '\n\n## Downloads\n\n[All three packages and release notes]('+url+'#downloads)\n')
    panel=intro('Solis 3.7.0 HF4','[Field guide](SOLIS.md) · [繁體中文](SOLIS.zh-TW.md)',
        'Install `WIDGETS/Solis3` and `SOUNDS/SOLIS`. For the fixed Solis Signature screens, back up the two matching files in `/IMAGES/` and copy only `splash.png` and `shutdown.png` there. The six themes affect the interface. Add **Solis3** to a full-screen zone. Choose **Default Theme** per model in Widget Settings. Keys 4 and 5 change the theme temporarily.\n\n安裝上述兩個資料夾，選擇全螢幕 Solis3。在各模型的 Widget Settings 設定 Default Theme。4、5 鍵只暫時切換。六套介面主題共用同一組 Solis Signature 開關機圖。先備份原圖，再複製 `splash.png` 和 `shutdown.png` 到 SD 卡的 `/IMAGES/`。')
    arcade=intro('AfterGlow 1.02 Community','[Flight guide](AfterGlow/README.md) · [繁體中文](AfterGlow/zh-TW.md)',
        'Install `WIDGETS/GlowFly`. Use a separate `ARCADE` model with both RF modules off and no receiver link. Assign Arm and Reset in Widget settings.\n\n用獨立的 ARCADE 模型，關閉內外射頻、確認沒有接收機連線，加入 GlowFly 並自行設定 Arm 和 Reset。')
    hashes=build(BOTH,system,(ROOT/'README.md').read_text(encoding='utf-8'))
    hashes+=build(DASH,common|dash,panel)
    hashes+=build(GAME,common|game,arcade)
    hashes+=archive(MODEL, {'main.lua':(ROOT/S/'main.lua').read_bytes()})
    hashes+=archive(PATCH, {n:(ROOT/S/n).read_bytes() for n in ('main.lua','c1.png','c3.png')})
    hashes+=archive(BOOT, artwork)
    (OUT/'SHA256SUMS').write_bytes(hashes.encode('ascii'))

if __name__=='__main__':
    main()
