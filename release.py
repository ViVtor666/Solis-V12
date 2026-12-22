"""Build the three distribution ZIPs from this checkout. Python 3.10+."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo
import re
import wave

ROOT = Path(__file__).resolve().parent
OUT = ROOT / 'dist'
VERSIONS = ('4.3.1-Alpha', '1.12')
SOLIS, GLOW = VERSIONS
BOTH = f'Solis-AfterGlow-V12-{SOLIS}-{GLOW}.zip'
DASH = f'Solis-V12-v{SOLIS}.zip'
GAME = f'AfterGlow-Simulator-V12-v{GLOW}-Community.zip'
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
    require(SOLIS.split('-')[0] in (ROOT/S/'main.lua').read_text(encoding='utf-8')[:200], 'Solis version')

    themes = (3, 1, 2, 0, 5, 6, 7, 8, 9, 13, 11, 12)
    items = files(S)
    pngs = {n for n in items if n.endswith('.png')}
    require(items - pngs == {f'{S}/{n}' for n in
            ('main.lua','nav.lua','scope.lua','sim.lua','rgb.lua','LICENSE.txt')}, 'Solis scripts')
    sky = {f'{S}/Sky/{t}/{a}.png' for t in themes for a in range(25)}
    require(files(S+'/Sky') == sky and len(files(S+'/Art')) == 200
            and len(pngs) == 570, 'incomplete Solis assets')
    sizes = {n: (202, 146) for n in sky}
    for t in themes:
        for prefix, size in [('rest',(320,240)),('rep',(320,240)),
                             ('nav',(198,164)),('n',(180,136))]:
            stem = 'night' if t == 0 and prefix == 'n' else prefix + str(t)
            sizes[f'{S}/{stem}.png'] = size
    require(set(sizes) <= pngs, 'missing dashboard assets')
    for path in sorted(pngs):
        with (ROOT/path).open('rb') as f:
            header = f.read(24)
        require(header.startswith(bytes.fromhex('89504e470d0a1a0a0000000d49484452')), path)
        if path in sizes:
            w, h = sizes[path]
            require(header[16:24] == w.to_bytes(4,'big') + h.to_bytes(4,'big'), path)
    for name in files('COPY/SOUNDS'):
        with wave.open(str(ROOT/name),'rb') as w:
            require(w.getnframes()>0 and w.getparams()[:3]==(1,2,32000),name)
    require(len(files('COPY/SOUNDS'))==15 and len(files('COPY/THEMES'))==36,'sound or theme pack incomplete')
    require(len(files('COPY'))==637 and files('COPY/IMAGES')=={'COPY/IMAGES/splash.png','COPY/IMAGES/shutdown.png'},'unexpected SD layout')
    require(all(not n.startswith(('COPY/SCRIPTS/','COPY/MODELS/','COPY/RADIO/')) for n in files('COPY')),'unexpected model or script')

def build(name,paths,guide):
    data={n:(ROOT/n).read_bytes() for n in sorted(paths)}
    data['README.md']=guide.encode('utf-8')
    listing = ''.join(f'{sha256(body).hexdigest()}  {path}\n'
                          for path, body in sorted(data.items()))
    data['FILES.sha256'] = listing.encode('utf-8')
    return archive(name, data)

def archive(name, data):
    require(len({n.lower() for n in data})==len(data),'case-insensitive collision')
    with ZipFile(OUT/name,'w',ZIP_DEFLATED) as z:
        for path,body in sorted(data.items()):
            stamp = (2026,12,21,22,0,0)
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

    signature()
    OUT.mkdir(exist_ok=True)
    common = {'LICENSE','Solis-AfterGlow-Quickstart.pdf','CHECKS.txt'} | files('Licenses')
    dash = (files('COPY') - files(G)) | {'SOLIS.md','SOLIS.zh-TW.md'} | files('tests/solis')
    dash |= files('Preview/v413') | {'Preview/v37/'+n for n in
            ('loss.png','no-gps.png','signature-countdown.png')}
    dash |= {'Preview/Pairs.wav','Preview/ModelTones.wav'}
    game = files(G) | files('AfterGlow') | {n for n in files('Preview/v37')
                                            if Path(n).name.startswith('arcade')}
    shots = files('Preview/v431')
    park = {'Preview/v431/'+n+'.png' for n in ('afterglow','poles','loft','twins','tuning')}
    tools = {'Preview/v431/'+n+'.png' for n in ('compact','guide','finder','lost',
                                               'link','flight','gps','trail','summary')}
    require(shots == park | tools, 'missing or unexpected preview')
    game |= park
    dash |= tools
    system = common | dash | game | {'START-HERE.txt'}
    url = 'https://github.com/ViVtor666/Solis-V12'
    def intro(title, links, steps):
        return ('# '+title+'\n\n'+links+' · [Quick start / 中英安裝](Solis-AfterGlow-Quickstart.pdf)\n\n'
                '## Installation\n\nBack up the SD card and disconnect the aircraft battery. '
                'Extract the ZIP and open COPY. 先備份 SD 卡，讓飛機斷電。解壓縮並打開 COPY。\n\n'+steps+
                '\n\n## Downloads\n\n[All packages and screenshots]('+url+'#downloads)\n')
    panel = intro('Solis '+SOLIS.replace('-',' '), '[Field guide](SOLIS.md) · [繁體中文](SOLIS.zh-TW.md)',
        'Move the old Solis3 folder to your backup. Install the complete WIDGETS/Solis3 and '
        'SOUNDS/SOLIS folders. Restart, add Solis3 full screen and select Widget Settings → Theme. '
        'Use a separate SIM model with both RF modules off and no receiver link for PC simulation.\n\n'
        '將舊版移到備份，完整複製 WIDGETS/Solis3 和 SOUNDS/SOLIS，重開機後加入全螢幕 Solis3。'
        '各模型在 Widget Settings → Theme 選擇主題。電腦模擬使用獨立的 SIM 模型，關閉內外射頻並確認沒有接收機連線。'
        '\n\nSolis was developed with Astra 6.3.')
    arcade = intro('AfterGlow '+GLOW+' Alpha Community','[Flight guide](AfterGlow/README.md) · [繁體中文](AfterGlow/zh-TW.md)',
        'Install WIDGETS/GlowFly. Use a separate ARCADE model with both RF modules off and no receiver link. '
        'Assign Arm and Reset in Widget Settings.\n\n安裝 WIDGETS/GlowFly，使用獨立的 ARCADE 模型，'
        '關閉內外射頻並確認沒有接收機連線，加入 GlowFly 並自行設定 Arm 和 Reset。')
    arcade += ('\nFor the Tuning menu, also assign Pause, Tune, Prev and Next. '
               '如需調校手感，請另設定 Pause、Tune、Prev 和 Next。\n')
    hashes = build(BOTH,system,(ROOT/'README.md').read_text(encoding='utf-8'))
    hashes += build(DASH,common|dash,panel)
    hashes += build(GAME,common|game,arcade)
    (OUT/'SHA256SUMS').write_bytes(hashes.encode('ascii'))

if __name__ == '__main__':
    main()
