import sys
import numpy as np
from PIL import Image, ImageOps
import config as C


def load_frame(path):
    """Load any photo as the camera-sized grayscale frame.
    Only this step is host-side; everything after it is bit-exact with hardware."""
    img = ImageOps.exif_transpose(Image.open(path)).convert("L")
    if img.size != (C.FRAME_W, C.FRAME_H):
        img = ImageOps.fit(img, (C.FRAME_W, C.FRAME_H), Image.BILINEAR)
    return np.asarray(img, dtype=np.uint8)


def frame_to_int8(frame):
    assert frame.shape == (C.FRAME_H, C.FRAME_W) and frame.dtype == np.uint8
    y0, x0 = (C.FRAME_H - C.CROP) // 2, (C.FRAME_W - C.CROP) // 2
    crop = frame[y0:y0 + C.CROP, x0:x0 + C.CROP].astype(np.int32)
    s = crop.reshape(C.IMG, C.BLOCK, C.IMG, C.BLOCK).sum(axis=(1, 3))
    avg = (s + (C.BLOCK * C.BLOCK) // 2) // (C.BLOCK * C.BLOCK)
    return (avg - 128).astype(np.int8)


def preprocess(path):
    return frame_to_int8(load_frame(path))


if __name__ == "__main__":
    x = preprocess(sys.argv[1])
    Image.fromarray((x.astype(np.int16) + 128).astype(np.uint8)).resize((256, 256), Image.NEAREST).save("preview.png")
    print("saved preview.png", x.shape, x.min(), x.max())
