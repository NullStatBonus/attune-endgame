"""Makes the pictures on the Goals cards: card_art.py <folder with <goal key>.png> (macOS, uses sips).
Each becomes a 256 x 128 TGA. The game stretches it back to 16:9."""
import pathlib, struct, subprocess, sys, tempfile

out = pathlib.Path(__file__).parent.parent / "AttuneEndgame/Images/Cards"
out.mkdir(parents=True, exist_ok=True)
for src in sorted(pathlib.Path(sys.argv[1]).glob("*.png")):
    with tempfile.TemporaryDirectory() as tmp:
        bmp = pathlib.Path(tmp) / "a.bmp"
        subprocess.run(["sips", "-s", "format", "bmp", "-z", "128", "256", src, "--out", bmp], check=True, capture_output=True)
        b = bmp.read_bytes()
    start, (w, h), bits = struct.unpack("<I", b[10:14])[0], struct.unpack("<ii", b[18:26]), struct.unpack("<H", b[28:30])[0]
    assert (w, abs(h)) == (256, 128) and bits in (24, 32), (src, w, h, bits)
    step, row = bits // 8, (w * bits // 8 + 3) // 4 * 4
    data = bytearray()
    for y in range(128):
        line = start + (y if h > 0 else 127 - y) * row
        for x in range(w):
            data += b[line + x * step:line + x * step + 3]
    (out / (src.stem + ".tga")).write_bytes(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, 128, 24, 0) + data)
