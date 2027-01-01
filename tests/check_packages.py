import json
import re
import plistlib
import struct
import subprocess
import tempfile
import tomllib
import zipfile
import zlib
from pathlib import Path


def dimensions(data):
    assert data[:8] == b"\x89PNG\r\n\x1a\n"
    return struct.unpack(">II", data[16:24])


def corner_pixel(data):
    # the first pixel has no neighbours, so its alpha is unchanged by any png filter
    offset = 8
    while offset + 12 <= len(data):
        length, kind = struct.unpack_from(">I4s", data, offset)
        if kind == b"IDAT":
            first = zlib.decompressobj().decompress(data[offset + 8:offset + 8 + length], 5)
            return first[1:]
        offset += length + 12
    raise AssertionError("missing PNG data")


config = tomllib.loads(Path("meow.toml").read_text())
bundle = "iKlassikaExtra.app"
with tempfile.TemporaryDirectory() as temp, zipfile.ZipFile(config["ipa"]["ipa"]["output"]) as ipa:
    subprocess.run(["dpkg-deb", "-R", config["deb"]["deb"]["output"], temp], check=True)
    root = Path(temp) / "Applications" / bundle
    files = {str(path.relative_to(root)): path for path in root.rglob("*") if path.is_file()}
    # only the deb can carry a setuid helper
    helper = files.pop("ikdpkg")
    assert helper.stat().st_mode & 0o7777 == 0o4755 and helper.read_bytes() == Path("build/fat/ikdpkg").read_bytes()
    assert b"com.apple.private.security.no-sandbox" in files["IKClient"].read_bytes()
    prefix = f"Payload/{bundle}/"
    assert {i.filename for i in ipa.infolist() if not i.is_dir()} == {prefix + name for name in files}
    for name, path in files.items():
        assert ipa.read(prefix + name) == path.read_bytes(), name
        mode = 0o755 if name == "IKClient" else 0o644
        assert path.stat().st_mode & 0o7777 == mode, name
        assert ipa.getinfo(prefix + name).external_attr >> 16 & 0o7777 == mode, name
    info = plistlib.loads(files["Info.plist"].read_bytes())
    assert info["CFBundleDisplayName"] == info["CFBundleName"] == "iKlassika"
    assert info["CFBundleExecutable"] == "IKClient"
    assert info["MinimumOSVersion"] == "5.0" and info["UIDeviceFamily"] == [1, 2]
    assert info["CFBundleIdentifier"] == "com.iklassikaextra.app"
    assert info["CFBundleShortVersionString"] == "1.1.0-stable"
    assert info["CFBundleVersion"] == "2"
    assert len(info["UIAppFonts"]) == 3
    for font in info["UIAppFonts"]:
        assert files[font].read_bytes()[:4] == b"\0\1\0\0"
    pack = files["emoji.pack"].read_bytes()
    magic, count = struct.unpack_from("<4sI", pack)
    assert magic == b"EXEM" and 0 < count <= 10000
    offset = 12 + count * 8
    for i in range(count):
        start, length = struct.unpack_from("<II", pack, 12 + i * 8)
        assert start == offset and 0 < length <= 131072
        offset += length
        assert offset <= len(pack) and max(dimensions(pack[start:offset])) <= 128
    assert offset == len(pack)
    translations = plistlib.loads(files["English.plist"].read_bytes())
    keys = set()
    for source in Path("src").rglob("*.m"):
        for literal in re.findall(r'IKText\(@("(?:[^"\\]|\\.)*")\)', source.read_text()):
            keys.add(json.loads(literal))
    assert keys == set(translations), keys.symmetric_difference(translations)
    for key, value in translations.items():
        assert value and not re.search("[а-яА-ЯёЁ]", value), key
        formats = r"%[.0-9l]*[@dfu%]"
        assert re.findall(formats, key) == re.findall(formats, value), key
    for scale, suffix in [(1, ""), (2, "@2x"), (3, "@3x")]:
        face = files[f"Icons/glyph-JetBrainsMonoFace{suffix}.png"]
        assert dimensions(face.read_bytes()) == (144 * scale, 144 * scale)
    icons = config["icons"]["home"]["sizes"]
    assert set(info["CFBundleIconFiles"]) == set(icons)
    for key in ["CFBundleIcons", "CFBundleIcons~ipad"]:
        assert set(info[key]["CFBundlePrimaryIcon"]["CFBundleIconFiles"]) == set(icons)
    for name, size in icons.items():
        data = files[name].read_bytes()
        assert data[25] == 6 and corner_pixel(data)[3] == 0, name
        assert dimensions(files[name].read_bytes()) == (size, size), name
    launch = config["launch"]["main"]["images"]
    background = bytes.fromhex(config["launch"]["main"]["background"].lstrip("#"))
    assert max(background) < 80
    for item in launch:
        assert corner_pixel(files[item["name"]].read_bytes())[:3] == background, item["name"]
        assert dimensions(files[item["name"]].read_bytes()) == tuple(item[k] * item["scale"] for k in ("width", "height"))
    assert {i["UILaunchImageName"] for i in info["UILaunchImages"]} == {i["name"].split("@")[0].split(".")[0] for i in launch}
    assert files["IKClient"].read_bytes() == Path("build/fat/IKClient").read_bytes()
    print(f"{len(files)} identical files, {len(icons)} icons, {len(launch)} launch images")
