import numpy as np
from PIL import Image, ImageDraw
import config as C

ARROW = [(-40, -12), (5, -12), (5, -32), (44, 0), (5, 32), (5, 12), (-40, 12)]


def draw(label, rng):
    img = Image.new("L", (C.FRAME_W, C.FRAME_H), int(rng.integers(150, 230)))
    d = ImageDraw.Draw(img)
    cx, cy = 160 + rng.integers(-10, 11), 120 + rng.integers(-10, 11)
    s, ink = rng.uniform(0.8, 1.15), int(rng.integers(10, 80))
    if label in ("LEFT", "RIGHT", "GO"):
        rot = {"RIGHT": lambda x, y: (x, y), "LEFT": lambda x, y: (-x, y), "GO": lambda x, y: (y, -x)}[label]
        d.polygon([(cx + s * rot(x, y)[0], cy + s * rot(x, y)[1]) for x, y in ARROW], fill=ink)
    elif label == "STOP":
        d.regular_polygon((int(cx), int(cy), int(40 * s)), 8, rotation=22, fill=ink)
    a = np.asarray(img, float) + rng.normal(0, 6, (C.FRAME_H, C.FRAME_W))
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


if __name__ == "__main__":
    rng = np.random.default_rng(C.SEED)
    for name in C.CLASSES:
        d = C.ROOT / "data" / "synth" / name
        d.mkdir(parents=True, exist_ok=True)
        for m in range(10):
            for i in range(20):
                draw(name, rng).save(d / f"m{m}_s1_{i:03d}.png")
    print("synthetic data written to data/synth")
