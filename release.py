"""Validate and build the two Solis archives. Python 3.10+, standard library."""
import hashlib
import wave
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DIST = ROOT / "dist"
VERSION = "2.4.4"
UPDATE = (
    "COPY/WIDGETS/Solis/main.lua",
    "COPY/WIDGETS/Solis/LICENSE.txt",
    "COPY/SCRIPTS/RGBLED/solis.lua",
    "COPY/SCRIPTS/TOOLS/SoliFX.lua",
    "COPY/SOUNDS/SOLIS/ssim.wav",
    "COPY/SOUNDS/SOLIS/smodel.wav",
)
NOTICES = ("LICENSE", "Licenses/OFL-inter.txt", "Licenses/OFL-space-grotesk.txt")
GUIDES = ("START-HERE.txt", "CHECKS.txt")
ALLOWED = {".md", ".png", ".txt", ".lua", ".yml", ".wav", ".mp4", ""}


def check(ok, detail):
    if not ok:
        raise ValueError(str(detail))


def pcm(path):
    with wave.open(str(path), "rb") as clip:
        check(clip.getparams()[:3] == (1, 2, 32000) and clip.getnframes() > 0, path)
        data = clip.readframes(clip.getnframes())
        check(len(data) == 2 * clip.getnframes(), path)
        return data


def validate():
    sd = ROOT / "COPY"
    check({p.name for p in sd.iterdir()} == set("WIDGETS THEMES SOUNDS IMAGES SCRIPTS".split()),
          "Unexpected radio folders")
    for path in (*UPDATE, *NOTICES, *GUIDES, "COPY/SCRIPTS/TOOLS/SoliLED.lua",
                 "COPY/SCRIPTS/RGBLED/locate.lua", "COPY/THEMES/Solis/theme.yml",
                 "Preview/FirstLight.mp4", "Preview/ModelTones.png"):
        check((ROOT / path).is_file(), path)
    for name in ("ThrHigh", "ArmBlock", "Failsafe", "RescueOff", "GPSRescue", "Legacy"):
        image = (ROOT / "Preview" / (name + ".png")).read_bytes()
        check(image[:8] == b"\x89PNG\r\n\x1a\n" and image[16:24] == bytes.fromhex("00000140000000f0"), name)
    for name in ("shutdown", "splash"):
        img = (sd / "IMAGES" / (name + ".png")).read_bytes()
        check(img[:8] == b"\x89PNG\r\n\x1a\n" and img[16:24] == bytes.fromhex("00000140000000f0"), name)
    wanted = {f"SOLIS/s{action}{n}.wav" for action in ("arm", "dis") for n in ("", 2, 3, 4, 5)}
    wanted.update(f"SOLIS/s{name}.wav" for name in ("link", "lost", "low", "sim", "model"))
    wanted.update(("en/SYSTEM/hello.wav", "en/SYSTEM/bye.wav"))
    clips = sorted(sd.rglob("*.wav"))
    check({p.relative_to(sd / "SOUNDS").as_posix() for p in clips} == wanted, "Check radio WAV paths")
    sounds = {p.stem: pcm(p) for p in clips}
    samples = pcm(ROOT / "Preview/Chimes.wav")
    for sec, name in enumerate(["hello", "", "", "", "ssim", "smodel", "slink",
                                "sarm", "sdis", "slost", "slow", "bye"]):
        if name:
            check(samples.startswith(sounds[name], sec * 64000), "Chimes.wav mismatch at " + name)
    pair = pcm(ROOT / "Preview/ModelTones.wav")
    check(0 <= pair.find(sounds["ssim"]) < pair.find(sounds["smodel"]), "Check model previews")
    for file in (UPDATE[0], UPDATE[2]):
        check(VERSION in (ROOT / file).read_text(encoding="utf-8")[:1000], file)


def archive(filename, names):
    path = DIST / filename
    with zipfile.ZipFile(path, "w") as z:
        for name in sorted(names):
            src = ROOT / name
            check(src.is_file() and not src.is_symlink() and src.resolve().is_relative_to(ROOT)
                  and src.suffix.lower() in ALLOWED and not any(s.startswith(".") for s in Path(name).parts), name)
            info = zipfile.ZipInfo(name)
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            z.writestr(info, src.read_bytes(), compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(path) as z:
        check(z.testzip() is None and z.namelist() == sorted(names), filename)
    return hashlib.sha256(path.read_bytes()).hexdigest() + "  " + filename


if __name__ == "__main__":
    validate()
    DIST.mkdir(exist_ok=True)
    files = {"README.md", *NOTICES, *GUIDES}
    for folder in ("COPY", "Licenses", "Preview", "OPTIONAL"):
        files.update(p.relative_to(ROOT).as_posix() for p in (ROOT / folder).rglob("*") if p.is_file())
    hashes = [
        archive(f"Solis-V12-v{VERSION}-Community.zip", files),
        archive(f"Solis-V12-v2.4-to-v{VERSION}.zip", (*GUIDES, *NOTICES, *UPDATE)),
    ]
    manifest = "\n".join(hashes) + "\n"
    (DIST / "SHA256SUMS").write_bytes(manifest.encode("ascii"))
    print(manifest, end="")
