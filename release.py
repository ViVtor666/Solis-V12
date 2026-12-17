"""Build a reproducible community release using only Python's standard library."""
import hashlib
import wave
import zipfile
from pathlib import Path

root = Path(__file__).resolve().parent
copy = root / 'COPY'
def check(ok, detail):
    if not ok:
        raise ValueError(detail)

check({p.name for p in copy.iterdir()} == set('WIDGETS THEMES SOUNDS IMAGES SCRIPTS'.split()), 'Unexpected radio folders')
for name in ('WIDGETS/Solis/main.lua','WIDGETS/Solis/LICENSE.txt','SCRIPTS/TOOLS/SoliFX.lua','SCRIPTS/TOOLS/SoliLED.lua','SCRIPTS/RGBLED/solis.lua','SOUNDS/en/SYSTEM/hello.wav','SOUNDS/en/SYSTEM/bye.wav','SOUNDS/SOLIS/sarm.wav','SOUNDS/SOLIS/ssim.wav'):
    check((copy/name).is_file(), name)
for name in ('shutdown','splash'):
    img = (copy/'IMAGES'/(name+'.png')).read_bytes()
    check(img[:8] == b'\x89PNG\r\n\x1a\n' and img[16:24] == bytes.fromhex('00000140000000f0'), name)
clips = list(copy.rglob('*.wav'))
check(len(clips) == 16, 'Expected 16 WAV files')
for p in clips:
    with wave.open(str(p),'rb') as f:
        check(f.getparams()[:3] == (1,2,32000) and f.getnframes()>0, p)
files = [root/n for n in ('LICENSE','README.md','START-HERE.txt','CHECKS.txt')]
for folder in ('COPY','Licenses','Preview','OPTIONAL'):
    files.extend(p for p in (root/folder).rglob('*') if p.is_file())
out = root/'dist'/'Solis-V12-v2.4-Community.zip'
out.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(out,'w') as z:
    for path in sorted(files):
        name = path.relative_to(root)
        check(not path.is_symlink() and path.resolve().is_relative_to(root) and path.suffix.lower() in {'.lua','.yml','.png','.txt','.wav','.md',''} and not any(x.startswith('.') for x in name.parts),name)
        z.writestr(zipfile.ZipInfo(name.as_posix()),path.read_bytes(),compress_type=zipfile.ZIP_DEFLATED)
with zipfile.ZipFile(out) as z:
    check(z.testzip() is None,'Archive validation failed')
print(hashlib.sha256(out.read_bytes()).hexdigest(),out.name)

# Minimal v2.3 update, preserving personal splash screens, audio and themes.
patch = out.with_name('Solis-V12-v2.3-to-v2.4.zip')
upgrade = ['COPY/'+p for p in (
    'IMAGES/shutdown.png', 'WIDGETS/Solis/main.lua', 'WIDGETS/Solis/LICENSE.txt',
    'SCRIPTS/RGBLED/solis.lua','SCRIPTS/RGBLED/locate.lua','SCRIPTS/TOOLS/SoliLED.lua')]
with zipfile.ZipFile(out) as src, zipfile.ZipFile(patch,'w') as dst:
    for name in ['LICENSE','START-HERE.txt','CHECKS.txt',*upgrade]:
        dst.writestr(zipfile.ZipInfo(name),src.read(name),compress_type=zipfile.ZIP_DEFLATED)
with zipfile.ZipFile(patch) as z:
    check(z.testzip() is None,'Upgrade archive validation failed')
print(hashlib.sha256(patch.read_bytes()).hexdigest(),patch.name)
