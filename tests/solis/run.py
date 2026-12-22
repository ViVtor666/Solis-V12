"""Run the Solis desktop tests with a local Lua 5.3 or 5.4 interpreter."""
from argparse import ArgumentParser
from pathlib import Path
from shutil import which
import subprocess


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument('release', type=Path, nargs='?', default=Path('COPY'),
                        help='release root, COPY folder or WIDGETS/Solis3')
    parser.add_argument('--lua', help='interpreter path (Lua 5.3 or 5.4)')
    parser.add_argument('--no-images', action='store_true',
                        help='accepted for 3.x compatibility, tests always run in memory')
    args = parser.parse_args()
    choices = [args.lua] if args.lua else ['lua5.4', 'lua5.3', 'lua54', 'lua53', 'lua', 'texlua']
    exe = next((which(cmd) for cmd in choices if which(cmd)), None)
    if not exe:
        parser.error('Install Lua 5.3 or 5.4 or specify --lua /path/to/lua')
    root = str(args.release.resolve())
    for name in ('run.lua', 'replay.lua'):
        driver = Path(__file__).with_name(name)
        result = subprocess.run([exe, str(driver), root])
        if result.returncode:
            return result.returncode
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
