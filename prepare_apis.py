#!/usr/bin/env python3
"""APIS 1.6.3 • Fetch the original portable ZIP or restore the Godot data files.
Requires Python 3.9+ with only the standard library. No installation or program launch.
Run without arguments for Windows, or with 'project' from the repository.
"""
import argparse
import hashlib
from pathlib import Path, PurePosixPath
import shutil
import stat
import tempfile
import urllib.request
import zipfile

BASE = "https://github.com/OmmCyberDuke/APIS/releases/download/v1.6.3/"
NAME = "Apis-1.6.3-Program-Windows-x64.zip"
ZIP = (NAME, 3144368185, "3a3c19e26afc89e757f340243791f59ec43207ac9a265986806bc924d4a8ac25")
PARTS = [
    (NAME + ".001", 1610612736, "5b7f40e39e0086145124cdb501dee36f6894f42f08548287ef79c5208e5f6740"),
    (NAME + ".002", 1533755449, "8a058b31e59591cf42b67f8b41494c69c9a448a2caff8b28ae3154c61d92bf56"),
]
ASSETS = [
    ("APIS-1.6.3-Assets-01.zip", 1170881044, "5ad844afc814c074db85ecee3005c6b1940c75693ad6e66651018523bfaa172e"),
    ("APIS-1.6.3-Assets-02.zip", 1215893613, "8123b0e7b07342522729c452f02a81da727a7ffbac19fe1bd2452cb75c313843"),
]
ROOT = Path(__file__).resolve().parent
BLOCK = 2 ** 20


def require(ok, message):
    if not ok:
        raise ValueError(message)


def digest(stream):
    h = hashlib.sha256()
    for chunk in iter(lambda: stream.read(BLOCK), b""):
        h.update(chunk)
    return h.hexdigest()


def check(path, info):
    name, size, wanted = info
    require(not path.is_symlink() and path.is_file(), f"Not a regular file: {path}")
    require(path.stat().st_size == size, f"Size mismatch: {path}")
    with path.open("rb") as stream:
        require(digest(stream) == wanted, f"SHA-256 mismatch: {path}")
    print("Verified", name, flush=True)


def append_part(folder, info, target, offline):
    name, size, wanted = info
    path = folder / name
    if path.exists():
        require(path.is_file() and not path.is_symlink(), f"Unexpected path: {path}")
        print("Reading", name, flush=True)
        stream = path.open("rb")
    else:
        require(not offline, f"Missing part: {path}")
        print("Downloading", name, flush=True)
        request = urllib.request.Request(BASE + name, headers={"User-Agent": "APIS-1.6.3"})
        stream = urllib.request.urlopen(request, timeout=120)
    done = 0
    h = hashlib.sha256()
    with stream:
        if hasattr(stream, "geturl"):
            require(stream.geturl().startswith("https://"), "Expected HTTPS")
        for chunk in iter(lambda: stream.read(BLOCK), b""):
            done += len(chunk)
            require(done <= size, f"Size limit exceeded: {name}")
            h.update(chunk)
            target.write(chunk)
            if done % (128 * BLOCK) < len(chunk):
                print(f"  {done // BLOCK} / {size // BLOCK} MiB", flush=True)
    require(done == size and h.hexdigest() == wanted, f"Damaged or incomplete: {name}")


def prepare(folder, result, pieces, offline):
    path = folder / result[0]
    if path.exists() or path.is_symlink():
        check(path, result)
    else:
        require(shutil.disk_usage(folder).free > result[1], "More free space required")
        with tempfile.TemporaryDirectory(dir=folder, prefix=".apis-") as tmp:
            stage = Path(tmp) / "download.partial"
            with stage.open("xb") as target:
                for piece in pieces:
                    append_part(folder, piece, target, offline)
            check(stage, result)
            require(not path.exists() and not path.is_symlink(), f"Destination exists: {path}")
            stage.rename(path)
    return path


def destination(name, allowed_roots):
    path = PurePosixPath(name)
    require(len(path.parts) >= 3 and path.parts[0] == "source", f"Wrong root: {name}")
    require(path.parts[1] in allowed_roots and not path.is_absolute(), f"Bad group: {name}")
    require(all(p not in (".", "..") and ":" not in p and "\\" not in p for p in path.parts), name)
    dest = ROOT.joinpath(*path.parts)
    require(dest.resolve() == dest and not dest.is_symlink(), f"Unexpected link: {name}")
    return dest


def restore(folder, offline):
    checks = ROOT / "source.sha256"
    require(checks.is_file() and (ROOT / "source/project.godot").is_file(),
            "Use the copy of this script at the root of the APIS repository.")
    manifest = {}
    for entry in checks.read_text("utf-8").splitlines():
        value, name = entry.split("  ", 1)
        require(name not in manifest and name.startswith("source/"), name)
        manifest[name] = value
    require(len(manifest) == 1238, "Incomplete version 1.6.3 manifest")
    restored = set()
    for archive in ASSETS:
        fn = prepare(folder, archive, [archive], offline)
        with zipfile.ZipFile(fn) as bundle:
            require(len(bundle.infolist()) == 344, "Unexpected archive inventory")
            for item in bundle.infolist():
                name = item.filename
                path = destination(name, {"geo", "art"})
                require(name in manifest and name not in restored, f"Unexpected asset: {name}")
                require(path.suffix in {".jpg", ".png", ".geo", ".bin", ".lod", ".inst", ".hdr"}, name)
                require(not stat.S_ISLNK(item.external_attr >> 16), name)
                restored.add(name)
                if path.exists():
                    continue
                path.parent.mkdir(parents=True, exist_ok=True)
                with tempfile.TemporaryDirectory(dir=path.parent, prefix=".apis-") as tmp:
                    stage = Path(tmp) / "asset.partial"
                    with bundle.open(item) as src, stage.open("xb") as dst:
                        shutil.copyfileobj(src, dst, BLOCK)
                    check_path(stage, manifest[name])
                    require(not path.exists() and not path.is_symlink(), name)
                    stage.rename(path)
        print("Checked bundle", fn.name, flush=True)
    require(len(restored) == 688, "Incomplete model and texture library")
    for name, value in manifest.items():
        dest = ROOT / name
        require(dest.resolve() == dest and dest.is_relative_to(ROOT / "source"), name)
        check_path(dest, value)
    print("Verified all 1238 project files. Open source/project.godot in Godot 4.8.")


def check_path(path, value):
    with path.open("rb") as src:
        require(digest(src) == value, f"Local change or checksum mismatch: {path}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=("windows", "project"), default="windows", nargs="?")
    parser.add_argument("--folder", type=Path, help="Local archive folder")
    parser.add_argument("--offline", action="store_true", help="Use only files already present")
    args = parser.parse_args()
    folder = (args.folder or (ROOT if args.target == "windows" else ROOT / "downloads")).resolve()
    folder.mkdir(exist_ok=True, parents=True)
    if args.target == "windows":
        result = prepare(folder, ZIP, PARTS, args.offline)
        print("Bontsd ki a ZIP-et, majd indítsd az Apis.exe fájlt.")
        print("Extract the ZIP, then start Apis.exe.", result)
    else:
        restore(folder, args.offline)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, zipfile.BadZipFile) as error:
        raise SystemExit(f"APIS could not finish. {error}")
