"""Validate a fresh, unsigned Godot APK. Restore the second icon reference for Android resource tools."""
from pathlib import Path
import sys, zipfile, struct, shutil

if not __debug__:
    raise SystemExit("Run this utility without Python optimizations.")
if len(sys.argv) != 2:
    raise SystemExit("Usage: python verify_export.py path/to/build/APIS-unsigned.apk")
raw = Path(sys.argv[1]).resolve(strict=True)
source = raw.parent.parent / "source"
if raw.name != "APIS-unsigned.apk" or raw.parent.name != "build" or not (source / "project.godot").is_file():
    raise SystemExit("Expected the Android project with source/ and build/APIS-unsigned.apk")
p = raw.with_name("APIS-checked.apk")
with zipfile.ZipFile(raw) as unsigned:
    if "META-INF/MANIFEST.MF" in unsigned.namelist() or "assets/code/mobile.gdc" not in unsigned.namelist():
        raise SystemExit("Expected the unsigned APIS export")
with raw.open("rb") as src, p.open("xb") as dst:
    shutil.copyfileobj(src, dst, 1024 * 1024)
theme="res/mipmap-anydpi-v26/themed_icon.xml"
icon="res/mipmap-anydpi-v26/icon.xml"
with zipfile.ZipFile(p, 'a',allowZip64=False) as file:
    names=set(file.namelist())
    assert len(names)==len(file.filelist)
    assert 'META-INF/MANIFEST.MF' not in names, 'An unsigned APK is required.'
    for asset in ["project.binary","mobile_geometry/pieces.json","code/mobile.gdc","code/instance_data.gdc","Forrasok.txt","geo/nest_clearance.inst"]:
        assert "assets/"+asset in names,asset
    for folder,suffix in [('mobile_geometry','.res'),('licenses','.txt'),('geo','.bin'),('geo','.json'),('shaders','.gdshaderinc'),('shaders','.gdshader')]:
        for f in (source/folder).glob('*'+suffix):
            assert 'assets/'+f.relative_to(source).as_posix() in names,f.name
    keep=('fieldloop','heights15','hill15','motion_','nest_clearance','plume_squirrel','touch_','trail15','watch_')
    for f in (source/'geo').glob('*.inst'):
        if f.stem.startswith(keep):assert 'assets/geo/'+f.name in names,f.name
    assert "assets/audio/footprints.inst" in names and "assets/geo/plots.bin" in names
    assert sum(1 for n in names if n.endswith("etc2.ctex"))>70
    assert not any(n.endswith(("s3tc.ctex","bptc.ctex")) for n in names)
    assert not any(n.lower().endswith(('.keystore','.pem','.jks','.p12','.dpapi','.ps1','.py','.sh','.exe','.env','.dmp')) for n in names)
    assert not any(n.startswith(("assets/off-load","assets/qa/","assets/pack_qa.")) for n in names)
    assert b'APIS surface: discarding stale EGL window' in file.read('classes.dex'), 'Missing APIS surface recovery'
    assert b'dispatchApisTouchEndpoint' in file.read('classes.dex'), 'Missing APIS final touch sample'
    assert icon in names
    # Godot reuses the themed vector at the main icon path and leaves its table entry.
    if theme not in names:
        alias=zipfile.ZipInfo(theme,date_time=file.getinfo(icon).date_time)
        alias.compress_type=file.getinfo(icon).compress_type
        file.writestr(alias,file.read(icon))
    libs=[n for n in names if n.endswith('.so')]
    abi={n.split('/')[1] for n in libs}
    assert len(abi)==1
    for name in libs:
        b=file.read(name)
        assert b[:5]==b'\x7fELF\x02'
        assert struct.unpack_from('<H',b,18)[0]==(183 if 'arm64-v8a' in abi else 62)
        phoff=struct.unpack_from('<Q',b,32)[0]
        stride,count=struct.unpack_from('<HH',b,54)
        aligns=[struct.unpack_from('<Q',b,i+48)[0] for i in range(phoff,phoff+stride*count,stride) if struct.unpack_from('<I',b,i)[0]==1]
        assert min(aligns)>=16384,(name,aligns)
    print("APIS assets / native libraries checked",len(names),sorted(abi),len(libs))

print("Checked unsigned export:", p)
