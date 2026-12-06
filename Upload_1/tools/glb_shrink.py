"""Shrink the textures inside a .glb so it loads fast in a web build.

Geometry is left untouched. Every embedded image is resized so its longest
side is at most --max, re-encoded (JPEG when it has no alpha, PNG otherwise),
and the binary chunk is repacked.

Usage: python3 glb_shrink.py in.glb out.glb --max 1024
"""
import argparse
import io
import json
import struct

from PIL import Image


def pad4(b: bytes, fill: bytes = b"\x00") -> bytes:
    return b + fill * ((4 - len(b) % 4) % 4)


def shrink(src: str, dst: str, max_side: int, jpeg_q: int = 85) -> None:
    data = open(src, "rb").read()
    magic, version, _ = struct.unpack("<4sII", data[:12])
    assert magic == b"glTF" and version == 2, "not a glTF 2 binary"
    jlen, jtype = struct.unpack("<II", data[12:20])
    gltf = json.loads(data[20:20 + jlen])
    off = 20 + jlen
    blen, btype = struct.unpack("<II", data[off:off + 8])
    binchunk = data[off + 8:off + 8 + blen]

    views = gltf["bufferViews"]
    image_views = {img["bufferView"]: i for i, img in enumerate(gltf.get("images", [])) if "bufferView" in img}

    new_bin = bytearray()
    for vi, view in enumerate(views):
        start = view.get("byteOffset", 0)
        chunk = binchunk[start:start + view["byteLength"]]
        if vi in image_views:
            img = Image.open(io.BytesIO(chunk))
            img.load()
            has_alpha = img.mode in ("RGBA", "LA") or (img.mode == "P" and "transparency" in img.info)
            if has_alpha:
                # Drop the alpha channel if it is fully opaque.
                a = img.convert("RGBA").getchannel("A")
                if a.getextrema() == (255, 255):
                    has_alpha = False
            if max(img.size) > max_side:
                scale = max_side / max(img.size)
                img = img.resize((max(1, round(img.width * scale)), max(1, round(img.height * scale))), Image.LANCZOS)
            out = io.BytesIO()
            gimg = gltf["images"][image_views[vi]]
            if has_alpha:
                img.convert("RGBA").save(out, "PNG", optimize=True)
                gimg["mimeType"] = "image/png"
            else:
                img.convert("RGB").save(out, "JPEG", quality=jpeg_q, optimize=True)
                gimg["mimeType"] = "image/jpeg"
            chunk = out.getvalue()
        while len(new_bin) % 4:
            new_bin.append(0)
        view["byteOffset"] = len(new_bin)
        view["byteLength"] = len(chunk)
        view["buffer"] = 0
        new_bin += chunk

    new_bin = pad4(bytes(new_bin))
    gltf["buffers"] = [{"byteLength": len(new_bin)}]
    jbytes = pad4(json.dumps(gltf, separators=(",", ":")).encode(), b" ")
    total = 12 + 8 + len(jbytes) + 8 + len(new_bin)
    with open(dst, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<II", len(jbytes), 0x4E4F534A))
        f.write(jbytes)
        f.write(struct.pack("<II", len(new_bin), 0x004E4942))
        f.write(new_bin)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--max", type=int, default=1024)
    a = ap.parse_args()
    shrink(a.src, a.dst, a.max)
