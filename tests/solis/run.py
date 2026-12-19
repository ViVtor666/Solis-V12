"""Run offline Solis 3.7 QA against an extracted release."""
import argparse
import csv
import hashlib
from pathlib import Path
import re
import sys

sys.dont_write_bytecode = True
from PIL import Image
from lupa import lua53
import numpy as np
import lcd565 as lcd
from appearance import THEMES, verify_pack, Appearance, SKINS

HERE = Path(__file__).resolve().parent
RADIO = (HERE / 'edge.lua').read_bytes()
NAV = RADIO + (HERE / 'navigation.lua').read_bytes()
THEME_NUMBERS = range(1, len(THEMES)+1)
PREFIX = b'/WIDGETS/Solis3/'


def load_release(path):
    directory = path / 'WIDGETS' / 'Solis3'
    if not directory.is_dir():
        directory = path
    if not (directory / 'main.lua').is_file():
        raise ValueError('Please supply the extracted release root or its Solis3 directory.')
    lcd.assets.clear()
    modules = {}
    for name in ['main.lua', 'nav.lua', 'rgb.lua']:
        modules[PREFIX + name.encode()] = (directory / name).read_bytes()
    for group, first, size in [('n', 'night', (180, 136)), ('s', 'scope', (320, 96)),
                               ('c', 'coast', (392, 86)), ('nav', 'nav0', (198, 164)),
                               ('rep', 'rep0', (320, 240)), ('rest', 'rest0', (320, 240))]:
        fingerprints = set()
        for i in SKINS:
            name = (first if i == 0 else group + str(i)) + '.png'
            with Image.open(directory / name) as img:
                if img.format != 'PNG' or img.size != size:
                    raise ValueError(f'Unexpected image {name} with dimensions {img.size}')
                lcd.assets[PREFIX + name.encode()] = np.asarray(img.convert('RGB'), np.int32) >> lcd.shifts
                fingerprints.add(hashlib.sha256(lcd.assets[PREFIX + name.encode()].tobytes()).digest())
        assert len(fingerprints) == len(THEMES), ('duplicate artwork', group)
    print(f'Widget {directory}')
    for key, data in modules.items():
        print(f'{key.decode()}  SHA256 {hashlib.sha256(data).hexdigest()}')
    return directory, modules


def labels(widget):
    # Match actually drawn A8 masks to the widget's own UI glyphs.
    def table(name):
        token = re.search(rb'^' + name + rb'\s*=\s*\{(.*?)\n\}', widget, re.S | re.M)
        if not token:
            raise ValueError('Missing widget label table ' + name.decode())
        return b'{' + token[1] + b'}'
    return b'local uiA,tinyA,wordsA=' + b','.join(table(n) for n in (b'ui', b'tiny', b'words')) + b'\n'


class Session:
    def __init__(self, modules):
        self.modules = modules
        self.images = {}
        self.led = {}
        self.driver = RADIO + labels(modules[PREFIX+b'main.lua'])
        self.rgb = self.driver + (HERE/'lights.lua').read_bytes()

    def capture(self, key, theme):
        key = key.decode()
        assert re.fullmatch('[a-z0-9-]+', key), key
        assert theme in THEME_NUMBERS and (key, theme) not in self.images
        assert np.all((lcd.screen >= 0) & (lcd.screen <= lcd.maximum)), ('unpainted pixels', key, theme)
        encoded = (lcd.screen[..., 0] << 11) + (lcd.screen[..., 1] << 5) + lcd.screen[..., 2]
        assert np.unique(encoded).size > 4, ('blank', key, theme)
        if key in ('cold-start', 'standby-offline', 'airborne-loss', 'ground-loss', 'fade', 'dismissed-offline'):
            source = lcd.assets[PREFIX + f'rest{SKINS[theme-1]}.png'.encode()]
            # Omit the header and no-link banner. The animated overlays only
            # affect a small fraction of the underlying full-width landscape.
            match = np.all(lcd.screen[26:213] == source[26:213], axis=2).mean()
            assert match >= 0.70, ('wrong standby pixels', key, theme, match)
        self.images[key, theme] = lcd.screen.astype(np.uint8)
        lcd.screen.fill(-1)

    def record(self, label, theme, t, slots):
        label = label.decode()
        assert (label, theme) not in self.led
        self.led[label, theme] = (t, *(slots[i] for i in range(1, 22)))

    def setup(self):
        lcd.screen.fill(-1)
        vm = lua53.LuaRuntime(encoding=None, unpack_returned_tuples=True)
        env = vm.globals()
        env[b'root'] = b''
        env[b'themeCount'] = len(THEMES)
        env[b'skins'] = vm.table_from(SKINS)
        env[b'modules'] = vm.table_from(self.modules)
        for func in [self.capture, self.record, lcd.mask, lcd.clip, lcd.line,
                     lcd.tri, lcd.rect, lcd.disc, lcd.bitmap, lcd.bitmapSize]:
            env[func.__name__.encode()] = func
        return vm

    def nav(self, case=None):
        vm = self.setup()
        cases = vm.execute(NAV, name='@navigation-test')
        if case is None:
            return sorted(n.decode() for n in cases.keys())
        cases[case.encode()]()
        if case == 'themes':
            for theme in THEME_NUMBERS:
                for a, b in [('flight', 'map'), ('summary', 'frozen'), ('summary', 'idle')]:
                    changed = np.any(self.images[a, theme] != self.images[b, theme], axis=2).sum()
                    assert changed > 120, ('screen did not switch', theme, a, b, changed)
            for page in ['flight', 'map', 'summary', 'frozen', 'idle']:
                self.distinct(page)

    def distinct(self, label):
        assert len({self.images[label, n].tobytes() for n in THEME_NUMBERS}) == len(THEMES), ('theme did not change', label)

    def lights(self, theme):
        vm = self.setup()
        return vm.execute(self.rgb, theme, name='@rgb-test')

    def verify_variants(self):
        for name in ['cold-start', 'standby-offline', 'airborne-loss', 'ground-loss', 'summary-offline', 'sim', 'legacy', 'pitch-up', 'inverted']:
            self.distinct(name)
        for name in ['standby-offline', 'arm', 'landed', 'summary-offline']:
            assert len({self.led[name, n][1:] for n in THEME_NUMBERS}) == len(THEMES), ('identical RGB themes', name)

    def save(self, directory):
        directory.mkdir(parents=True, exist_ok=True)
        for (key, theme), data in self.images.items():
            name = f'{theme:02d}-{THEMES[theme-1]}-{key}.png'
            pixels = (data.astype(np.int32)*255//lcd.maximum).astype(np.uint8)
            Image.fromarray(pixels).save(directory / name)
        with (directory / 'rgb.csv').open('w', encoding='utf-8', newline='') as f:
            writer = csv.writer(f)
            writer.writerow(['theme', 'state', 'ticks_10ms'] +
                            [f'slot{i}_{c}' for i in range(7) for c in 'RGB'])
            for (label, theme), data in self.led.items():
                writer.writerow([THEMES[theme-1], label, *data])
        print(f'{len(self.images)} native PNGs and {len(self.led)} RGB records written to {directory}')


def main():
    if not __debug__:
        raise RuntimeError('Run without -O so assertions are enabled.')
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('release', type=Path, help='Extracted release root or folder with main.lua, rgb.lua and nav.lua')
    where = ap.add_mutually_exclusive_group()
    where.add_argument('--out', type=Path, default=HERE.parent/'frames', help='PNG and CSV output directory')
    where.add_argument('--no-images', action='store_true', help='Test in memory without writing any files')
    args = ap.parse_args()
    folder, modules = load_release(args.release.resolve())
    verify_pack(args.release.resolve())
    out = args.out.resolve()
    if not args.no_images and (out == folder or folder in out.parents or HERE.parent not in out.parents):
        raise ValueError('Choose --out outside the Solis widget directory.')
    session = Session(modules)
    failures = []
    cases = session.nav()
    assert len(cases) == 31, 'incomplete navigation fixture'
    for name in cases:
        try:
            session.nav(name)
            print('PASS navigation', name)
        except Exception as err:
            failures.append(name)
            print('FAIL navigation', name, err, file=sys.stderr)
    total = 0
    for theme, name in enumerate(THEMES, 1):
        try:
            count = session.lights(theme)
            total += count
            print(f'PASS {name}  {count} RGB frames')
        except Exception as err:
            failures.append(name)
            print('FAIL RGB', name, err, file=sys.stderr)
    suite = Appearance(session)
    try:
        suite.run()
    except Exception as err:
        failures.append('appearance')
        print('FAIL appearance', err, file=sys.stderr)
    if failures:
        print('Failed cases', ', '.join(failures), file=sys.stderr)
        return 1
    session.verify_variants()
    if not args.no_images:
        session.save(out)
    print(f'PASS  {len(cases)} navigation cases, {suite.count} appearance cases, {len(THEMES)} themes and {total} seven-slot LED frames')
    return 0


if __name__ == '__main__':
    sys.exit(main())
