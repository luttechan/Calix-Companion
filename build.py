"""Self-contained Calix Companion release builder. Python 3.11+."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec, utils

ROOT = Path(__file__).resolve().parent
VERSION = "1.0.3"
PRODUCT = "Calix Companion"
NAME = f"Calix-Companion-{VERSION}-Setup-x64.exe"
ASSET = re.compile(r"orchard-(?:companion|memo|genesis|film)-[A-Za-z0-9_-]{1,144}\.(?:webp|png|json|mp3)")


def digest(path):
    with path.open("rb") as src:
        return hashlib.file_digest(src, "sha256").hexdigest()


def encode(obj):
    return json.dumps(obj, sort_keys=True, ensure_ascii=True, separators=(",", ":")).encode("ascii")


def signed(key, kind, **payload):
    if not isinstance(key.curve, ec.SECP256R1):
        raise ValueError("P-256 signing key required")
    message = encode(dict(kind=kind, schema=1, product=PRODUCT, version=VERSION, **payload))
    signature = key.sign(message, ec.ECDSA(hashes.SHA256()))
    key.public_key().verify(signature, message, ec.ECDSA(hashes.SHA256()))
    r, s = utils.decode_dss_signature(signature)
    return encode(dict(signed=message.decode("ascii"), signature=f"{r:064x}{s:064x}"))


def encode_asset(source, stage, ffmpeg):
    target = stage / source.name
    if source.suffix == ".png" and source.stat().st_size >= 350_000:
        smaller = target.with_suffix(".webp")
        subprocess.run([ffmpeg, "-nostdin", "-v", "error", "-y", "-i", str(source),
                        "-frames:v", "1", "-c:v", "libwebp", "-quality", "94",
                        "-compression_level", "5", str(smaller)], check=True)
        if 0 < smaller.stat().st_size < source.stat().st_size:
            return smaller
    shutil.copyfile(source, target)
    return target


def pack(stage, private_key):
    stage.mkdir(parents=True, exist_ok=True)
    ffmpeg = os.environ.get("CALIX_FFMPEG") or shutil.which("ffmpeg")
    if not ffmpeg:
        raise ValueError("FFmpeg with libwebp required")
    index, stems = {}, set()
    for source in sorted((ROOT / "assets").iterdir()):
        if not ASSET.fullmatch(source.name) or not source.is_file() or source.is_symlink():
            raise ValueError("Unexpected file " + source.name)
        if source.stem.casefold() in stems or (source.suffix == ".json" and source.name != "orchard-companion-poses.json"):
            raise ValueError("Ambiguous media " + source.name)
        stems.add(source.stem.casefold())
        target = encode_asset(source, stage, ffmpeg)
        length = target.stat().st_size
        if not 0 < length <= 20 * 1024 * 1024:
            raise ValueError("Invalid media size " + source.name)
        index[target.name] = [length, digest(target)]
    for req in ("orchard-companion-poses", "orchard-companion-menu", "orchard-companion-graduation-score-autumn"):
        if req not in stems:
            raise ValueError("Missing " + req)
    layout = json.loads((stage / "orchard-companion-poses.json").read_bytes())
    for role in ("clone", "gana", "lisette"):
        if [len(page[2]) for page in layout[role]] != [16, 16, 16, 16, 8, 8]:
            raise ValueError(f"Bad pose count for {role}")
        for page in range(6):
            if f"orchard-companion-{role}-pose{page}" not in stems:
                raise ValueError(f"Missing pose sheet {page} for {role}")
    receipt = stage / "companion.json"
    receipt.write_bytes(signed(private_key, "content", files=index))
    if receipt.stat().st_size > 128 * 1024:
        raise ValueError("Oversized receipt")
    index[receipt.name] = [receipt.stat().st_size, digest(receipt)]
    return index


def actions(index, stage):
    put = ["!macro put_assets"]
    drop = ["!macro drop_assets DIR"]
    for name, stamp in sorted(index.items()):
        if name != "companion.json" and not ASSET.fullmatch(name):
            raise ValueError("Unexpected name")
        item = stage / name
        if item.is_symlink() or [item.stat().st_size, digest(item)] != stamp:
            raise ValueError("Stale asset " + name)
        put.append(f'  File "{item}"')
        drop.append('  Delete "${DIR}\\' + name + '"')
    return "\n".join(put + ["!macroend"] + drop + ["!macroend", ""])


def build(out, private_key, isolated=False):
    compiler = os.environ.get("MAKENSIS") or shutil.which("makensis") or str(
        Path(os.environ["LOCALAPPDATA"]) / "tauri/NSIS/makensis.exe")
    if not Path(compiler).is_file():
        raise ValueError("NSIS 3 required")
    out = out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    stage = out / "media"
    index = pack(stage, private_key)
    listing = out / "companion-content.nsh"
    listing.write_text(actions(index, stage), encoding="utf-8-sig")
    launcher = out / "Calix Companion.exe"

    def compile_nsis(script, **values):
        flags = [f"/D{k}={v}" for k, v in values.items()]
        subprocess.run([compiler, "/V2", "/INPUTCHARSET", "UTF8", f"/DMARK={ROOT / 'companion.ico'}",
                        f"/DVERSION={VERSION}", *flags, str(ROOT / script)], cwd=ROOT, check=True)

    compile_nsis("launcher.nsi", OUTPUT=launcher)
    installer = out / NAME
    opts = {"ISOLATED": out / "Programs/Calix Companion"} if isolated else {}
    size = (sum(n for n, _ in index.values()) + launcher.stat().st_size) // 1024 + 1
    compile_nsis("setup.nsi", OUTPUT=installer, LAUNCHER=launcher, SIZE=size, LIST=listing, **opts)
    release = out / "Calix-Companion.json"
    release.write_bytes(signed(private_key, "installer", name=NAME, size=installer.stat().st_size,
                               sha256=digest(installer), content=digest(stage / "companion.json")))
    (out / "SHA256SUMS.txt").write_text("".join(
        f"{digest(f)}  {f.name}\n" for f in (installer, release)), encoding="ascii")
    print("media", len(index)-1, "setup", installer, installer.stat().st_size, digest(installer))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--isolated", action="store_true", help="Install in build folder, without OS registration")
    parser.add_argument("--key", type=Path, help="Path to encrypted P-256 PEM outside this checkout")
    args = parser.parse_args()
    if args.key:
        from getpass import getpass
        key = serialization.load_pem_private_key(args.key.read_bytes(), getpass("Signing key password: ").encode())
    elif args.isolated:
        key = ec.generate_private_key(ec.SECP256R1())
    else:
        parser.error("Provide a signing key with --key, or run --isolated")
    build(ROOT / "build" / ("qa" if args.isolated else "release"), key, args.isolated)
