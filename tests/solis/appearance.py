"""Color packs, on-radio state changes, display coverage and artwork selection."""
from collections import Counter
from pathlib import Path
import re
import wave

import numpy as np
from PIL import Image
import lcd565 as lcd

THEMES = ('Orbit', 'Aurora', 'Eclipse', 'Daybreak', 'Apex', 'Canopy')
SKINS = (0, 1, 2, 3, 5, 6)
# FOCUS and PRIMARY2, including unrecognized pairs and the S35 Original alias.
SCHEMES = {
    1: (0x68D7FF, 0x020A12), 2: (0x47F5CE, 0x03191B),
    3: (0xFFD15E, 0x130D06), 4: (0xFF993D, 0x071C37),
    -4: (0xD3A2FF, 0x110D28), 5: (0xFF947E, 0x0C090E),
    6: (0xD8ED8A, 0x050E0A), 0: (0x927631, 0x304728),
    -1: (0x68D7FF, 0x071C37), -2: (0x47F5CE, 0x125273),
    -3: (0xFFAD64, 0x080D21),
}

def verify_signature(path):
    """Check solid sky and dark mountain detail after V12 RGB565 conversion."""
    with Image.open(path) as im:
        assert im.mode == 'RGB' and im.size == (320, 240), path
        colors = (np.asarray(im, dtype=np.int32) >> [3, 2, 3]) @ [2048, 32, 1]
    # These strips omit the stars, wordmark, halo and horizon.
    for sky in (colors[48:140, :72], colors[48:140, -72:]):
        assert np.all(sky == 0x0021), ('uneven Signature sky', path)
    assert not np.any(colors == 0x0001), ('near-black green dropout', path)
    # Check for an isolated dark pixel in a flat area of the foothills.
    low = colors[215:]
    c = low[1:-1, 1:-1]
    neighbors = np.stack((low[1:-1, :-2], low[1:-1, 2:], low[:-2, 1:-1], low[2:, 1:-1]))
    dark = (c >> 11 <= 1) & (((c >> 5) & 63) <= 3) & ((c & 31) <= 3)
    single = dark & np.all(neighbors != c, axis=0)
    for neighbor in neighbors:
        assert not np.any(single & ((neighbors == neighbor).sum(axis=0) >= 3)), ('shadow speckle', path)


def verify_pack(root):
    """When supplied the full archive, also test the optional EdgeTX files."""
    assert len({(a & 0xF8FCF8, b & 0xF8FCF8) for a, b in SCHEMES.values()}) == len(SCHEMES)
    if not any((root / key).exists() for key in ('THEMES', 'BOOT', 'IMAGES', 'SOUNDS')):
        print('Widget-only check. Optional global files omitted.')
        return
    # Direct copy packages contain a single active boot pair in IMAGES.
    # The earlier themes collection supplied a BOOT subdirectory per theme.
    grouped_boot = (root / 'BOOT').is_dir()
    if not grouped_boot:
        for name in ('splash.png', 'shutdown.png'):
            verify_signature(root / 'IMAGES' / name)
        print('PASS Signature RGB565 sky and mountain shadows')
        names = ['slink', 'slost', 'slow', 'smodel', 'ssim']
        names += [prefix + suffix for prefix in ('sarm', 'sdis') for suffix in ('', '2', '3', '4', '5')]
        for name in names:
            with wave.open(str(root / 'SOUNDS' / 'SOLIS' / (name + '.wav')), 'rb') as sound:
                assert (sound.getnchannels(), sound.getsampwidth(), sound.getframerate()) == (1, 2, 32000), name
                n = sound.getnframes()
                assert n > 0 and len(sound.readframes(n)) == n * 2, ('truncated audio', name)
        print(f'PASS {len(names)} PCM sound files')
    colors = set('PRIMARY1 PRIMARY2 PRIMARY3 SECONDARY1 SECONDARY2 SECONDARY3 '
                 'FOCUS EDIT ACTIVE WARNING DISABLED QM_BG QM_FG'.split())
    for theme, name in enumerate(THEMES, 1):
        prefix = 'S36' if theme in (1, 5, 6) else 'S35'
        palette = root / 'THEMES' / (prefix + name)
        boot = root / 'BOOT' / f'{theme:02d}-{name}' if grouped_boot else root / 'IMAGES'
        # The shipped theme files use simple hex color records.
        source = (palette / 'theme.yml').read_text(encoding='utf-8-sig')
        entries = re.findall(r'^[ \t]+([A-Z0-9_]+):[ \t]+0x([a-fA-F0-9]{6})[ \t]*$', source, re.M)
        data = {key: int(value, 16) for key, value in entries}
        assert set(data) == colors and len(entries) == len(colors), ('theme colors', name)
        assert (data['FOCUS'], data['PRIMARY2']) == SCHEMES[theme], ('unexpected menu palette', name)
        images = [palette / 'logo.png', palette / 'background_320x240.png']
        if grouped_boot or theme == 1:
            images.extend([boot / 'splash.png', boot / 'shutdown.png'])
        images.extend(palette / f'screenshot{i}.png' for i in (1, 2, 3))
        for path in images:
            with Image.open(path) as im:
                expected = (160, 48) if path.name == 'logo.png' else (320, 240)
                assert im.format == 'PNG' and im.size == expected, (path, im.size, expected)
                im.verify()
    print(f'PASS {len(THEMES)} global palettes, backgrounds, previews and {len(THEMES) if grouped_boot else 1} boot/shutdown pair(s)')


class Appearance:
    def __init__(self, session):
        self.session = session
        self.code = session.driver + (Path(__file__).parent / 'appearance.lua').read_bytes()
        self.count = 0
        self.pages = Counter()
        self.moving = Counter()
        self.cache = {}

    @staticmethod
    def clearScreen():
        lcd.screen.fill(-1)

    def motionCheck(self, theme, now, enabled):
        pixels = lcd.screen
        if now == 0:
            self.reference = pixels.copy()
            return
        delta = np.any(pixels != self.reference, axis=-1)
        if enabled:
            assert not delta[:25].any() and not delta[213:].any(), ('motion over status', theme, now)
            self.moving[theme] += int(delta[25:213].sum())
        else:
            assert not delta.any(), ('Still moved', theme, now)

    def checkPage(self, page, skin):
        page = page.decode()
        theme = SKINS.index(skin) + 1
        assert lcd.screen.min() >= 0 and np.all(lcd.screen <= lcd.maximum), ('display gap', page, theme)
        self.pages[page] += 1
        if page == 'cache':
            area = lcd.screen[51:164, 70:250]
            if theme in self.cache:
                assert np.array_equal(area, self.cache[theme]), ('stale palette after retheme', theme)
            else:
                self.cache[theme] = area.copy()
        if page in ('rest','help','hazard'):
            art = lcd.assets[f'/WIDGETS/Solis3/rest{skin}.png'.encode()]
            assert np.array_equal(lcd.screen[214:237,116:210],art[214:237,116:210]), ('standby center is not clean', theme, page)
        if page == 'rest':
            art = lcd.assets[f'/WIDGETS/Solis3/rest{skin}.png'.encode()]
            same=np.all(lcd.screen==art, axis=2)
            assert same[[0,1,23,24,213,214,238,239]].all(), ('overdrawn edges',theme)
            rows=np.r_[0:25,213:240]
            assert same[rows,:5].all() and same[rows,-5:].all(), ('overdrawn corners',theme)
            if not same[:,:5].all() or not same[:,-5:].all():
                yy,xx=np.where(~same[:,np.r_[0:5,315:320]])
                # The Daybreak flock and the Apex bird animate into the left and right edges.
                assert theme in (4,5) and min(yy)>=55 and max(yy)<125 and len(yy)<25
            assert same.mean()>.93, ('lost background coverage', theme)
            match = np.all(lcd.screen[25:213] == art[25:213], axis=2).mean()
            assert match > .7, ('wrong standby art', theme, match)
        if page in ('sim', 'legacy', 'pitch-up', 'pitch-down', 'inverted', 'knife-edge', 'camera'):
            if (page, theme) not in self.session.images:
                self.session.capture(page.encode(), theme)

    def scenario(self, case='', theme=1, compact=False):
        vm = self.session.setup()
        env = vm.globals()
        env[b'schemes'] = vm.table_from(SCHEMES, recursive=True)
        env[b'compact'] = compact
        for callback in (self.clearScreen, self.motionCheck, self.checkPage):
            env[callback.__name__.encode()] = callback
        tests = vm.execute(self.code, name='@appearance-test')
        if not case:
            return sorted(key.decode() for key in tests.keys())
        tests[case.encode()](theme)
        self.count += 1

    def run(self):
        cases = self.scenario()
        assert len(cases) == 23, 'incomplete appearance fixture'
        for case in cases:
            for compact in ((False, True) if case in ('independent', 'default_theme') else (False,)):
                for i, name in enumerate(THEMES, 1):
                    try:
                        self.scenario(case, i, compact)
                    except Exception as exc:
                        raise AssertionError((case, name, compact, str(exc))) from exc
            print('PASS appearance', case)
        assert len({frame.tobytes() for frame in self.cache.values()}) == len(THEMES), 'identical flight panels'
        for theme in range(1, len(THEMES)+1):
            assert self.moving[theme] > 12, ('no standby motion', theme)
            frames = self.session.images
            up, down = (frames[key, theme][51:164, 70:250] for key in ('pitch-up', 'pitch-down'))
            assert np.any(up != down, axis=2).mean() > .4, ('pitch did not change scene', theme)
        print(f'PASS {self.count} appearance cases, {sum(self.pages.values())} rendered frames')
