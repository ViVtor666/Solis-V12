"""Validate and build the suite, both standalone packages and the Solis patch. Python 3.10+, standard library."""
import hashlib
import re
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
ALLOWED = {".md", ".png", ".txt", ".lua", ".yml", ".wav", ".mp4", ".pdf", ""}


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


GAME = "1.00"
PDF = "Solis-AfterGlow-Quickstart.pdf"
WIDGET = "COPY/WIDGETS/GlowFly/"
COMPLETE = f"Solis-AfterGlow-V12-{VERSION}-{GAME}.zip"
STANDALONE = f"AfterGlow-Simulator-V12-v{GAME}-Community.zip"


def paths(folder):
    return {p.relative_to(ROOT).as_posix() for p in (ROOT / folder).rglob("*") if p.is_file()}


def check_sim():
    names = {"main", "city", "course", "draw", "impact", "lights", "motor", "physics"}
    expected = {WIDGET + part + ".lua" for part in names}
    check(paths(WIDGET) == expected, "GlowFly requires exactly eight Lua files")
    script = (ROOT / WIDGET / "main.lua").read_text(encoding="utf-8")
    check(re.findall(r'\{"(\w+)",SWITCH,(.*?)\}', script) == [
        (key, "0") for key in "Reset Next FPS Pause Prev Tune Arm CrashFlip Angle".split()
    ], "Check public defaults and their order")
    template = (ROOT / "AfterGlow/Template/model912.yml").read_text(encoding="utf-8")
    check('name: "ARCADE"' in template and 'widgetName: "GlowFly"' in template
          and 'modelRegistrationID: ""' in template, "ARCADE identity")
    check(re.findall(r"unsignedValue: (\S+)", template) == ["0"] * 9 and
          template.count("ColorLuaOverride: ON") == 12, "Template bindings or lights")
    check(not re.search(r"^ *(moduleData|mixData|customFn|telemetrySensors):", template, re.M),
          "Template must not supply modules, mixers, functions or telemetry")
    check(paths("AfterGlow/Template") == {"AfterGlow/Template/model912.yml"}, "Extra model")
    check((ROOT / PDF).read_bytes().startswith(b"%PDF-"), PDF)
    for name in paths("AfterGlow/Screens"):
        png = (ROOT / name).read_bytes()
        check(png[:8] == b"\x89PNG\r\n\x1a\n" and png[16:24] == bytes.fromhex("00000140000000f0"), name)
    for name in ("README.md", "zh-TW.md"):
        doc = (ROOT / "AfterGlow" / name).read_text(encoding="utf-8")
        for link in re.findall(r"\]\(([^)#]+)", doc):
            if not link.startswith("https://"):
                check((ROOT / "AfterGlow" / link).exists(), link)
    return expected


def archive(filename, names, aliases=None):
    path = DIST / filename
    aliases = aliases or {}
    with zipfile.ZipFile(path, "w") as z:
        for name in sorted(names):
            src = ROOT / aliases.get(name, name)
            check(src.is_file() and not src.is_symlink() and src.resolve().is_relative_to(ROOT)
                  and src.suffix.lower() in ALLOWED and not any(s.startswith(".") for s in Path(name).parts), name)
            info = zipfile.ZipInfo(name)
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            data = src.read_bytes()
            if filename == COMPLETE and name == "START-HERE.txt":
                # Keep the two original Solis archives byte-for-byte reproducible.
                data = ((ROOT / "AfterGlow/START.txt").read_bytes() +
                        b"\n\nSOLIS DASHBOARD AND SIM STICK MONITOR  /  2.4.4\n" +
                        data.removeprefix(b"\xef\xbb\xbf"))
            z.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(path) as z:
        check(z.testzip() is None and z.namelist() == sorted(names), filename)
    return hashlib.sha256(path.read_bytes()).hexdigest() + "  " + filename


if __name__ == "__main__":
    validate()
    glow = check_sim()
    DIST.mkdir(exist_ok=True)
    sd = paths("COPY")
    check(all(n.split("/")[1] in {"WIDGETS", "THEMES", "SOUNDS", "IMAGES", "SCRIPTS"}
              for n in sd), "Extra radio directory")
    check(all(n.startswith(("COPY/WIDGETS/Solis/", WIDGET)) for n in paths("COPY/WIDGETS")),
          "Unrecognized widget")
    solis = {"README.md", *NOTICES, *GUIDES} | (sd - glow)
    for folder in ("Licenses", "Preview", "OPTIONAL"):
        solis.update(paths(folder))
    simulator = glow | paths("AfterGlow") | {"LICENSE", PDF}
    complete = solis | simulator | {"SOLIS.md"}
    check({n for n in simulator if n.startswith("COPY/")} == glow, "Simulator payload")
    check(not glow.intersection(solis) and sd.issubset(complete), "Unexpected component overlap")
    hashes = [
        archive(f"Solis-V12-v{VERSION}-Community.zip", solis, {"README.md": "SOLIS.md"}),
        archive(f"Solis-V12-v2.4-to-v{VERSION}.zip", (*GUIDES, *NOTICES, *UPDATE)),
        archive(STANDALONE, simulator | {"START-HERE.txt"}, {"START-HERE.txt": "AfterGlow/START.txt"}),
        archive(COMPLETE, complete),
    ]
    manifest = "\n".join(hashes) + "\n"
    (DIST / "SHA256SUMS").write_bytes(manifest.encode("ascii"))
    print(manifest, end="")
